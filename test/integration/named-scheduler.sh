#!/usr/bin/env bash
set -euo pipefail

export KUBECONFIG
KUBECONFIG="$(mktemp)"
trap 'rm -f "$KUBECONFIG"' EXIT
kind get kubeconfig --name "${KIND_CLUSTER:-atlas-smoke}" >"$KUBECONFIG"
namespace="$(kubectl create -f - -o jsonpath='{.metadata.name}' <<'YAML'
apiVersion: v1
kind: Namespace
metadata:
  generateName: atlas-smoke-
YAML
)"

cleanup() {
  status=$?
  trap - EXIT
  if (( status != 0 )); then
    kubectl -n "$namespace" get pods,leases,events -o wide || true
    kubectl -n "$namespace" logs deployment/smoke-atlas --all-containers || true
  fi
  helm -n "$namespace" uninstall smoke --ignore-not-found --timeout 60s || true
  kubectl delete namespace "$namespace" --wait=false || true
  rm -f "$KUBECONFIG"
  exit "$status"
}
trap cleanup EXIT

helm upgrade --install smoke deploy/helm/atlas \
  --namespace "$namespace" --wait --timeout 120s

for scheduler in atlas default-scheduler; do
  kubectl -n "$namespace" apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: smoke-$scheduler
spec:
  schedulerName: $scheduler
  restartPolicy: Never
  containers:
    - name: pause
      image: registry.k8s.io/pause:3.10
YAML

  kubectl -n "$namespace" wait "pod/smoke-$scheduler" \
    --for=condition=PodScheduled --timeout=90s
  node="$(kubectl -n "$namespace" get "pod/smoke-$scheduler" -o jsonpath='{.spec.nodeName}')"
  test -n "$node"
  pod_uid="$(kubectl -n "$namespace" get "pod/smoke-$scheduler" -o jsonpath='{.metadata.uid}')"
  for (( attempt=1; attempt<=15; attempt++ )); do
    reporters="$(kubectl -n "$namespace" get events.events.k8s.io \
      --field-selector "regarding.uid=$pod_uid,reason=Scheduled" \
      -o jsonpath='{range .items[*]}{.reportingController}{"\n"}{end}')"
    if grep -Fxq "$scheduler" <<<"$reporters"; then
      break
    fi
    if (( attempt == 15 )); then
      printf 'Missing Scheduled event from %s for pod %s\n' "$scheduler" "$pod_uid" >&2
      exit 1
    fi
    sleep 2
  done
  printf '%s bound smoke pod to %s\n' "$scheduler" "$node"
done
