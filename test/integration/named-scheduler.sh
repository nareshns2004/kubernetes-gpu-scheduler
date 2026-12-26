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
    kubectl -n "$namespace" get pods,deployments -o wide || true
    kubectl -n "$namespace" get lease smoke-atlas -o yaml || true
    kubectl -n "$namespace" get events --sort-by=.metadata.creationTimestamp || true
    kubectl -n "$namespace" describe pods || true
    kubectl -n "$namespace" logs deployment/smoke-atlas --all-containers || true
  fi
  helm -n "$namespace" uninstall smoke --ignore-not-found --timeout 60s || true
  kubectl delete namespace "$namespace" --wait=false || true
  rm -f "$KUBECONFIG"
  exit "$status"
}
trap cleanup EXIT

image_args=()
if [[ "${ATLAS_WRAPPER:-0}" == 1 ]]; then
  image_args=(--set image.repository=atlas-scheduler --set image.tag=smoke --set image.pullPolicy=Never)
fi

helm upgrade --install smoke deploy/helm/atlas \
  "${image_args[@]}" --namespace "$namespace" --wait --timeout 120s

kubectl -n "$namespace" wait lease/smoke-atlas \
  --for=jsonpath='{.spec.holderIdentity}' --timeout=60s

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
    events="$(kubectl -n "$namespace" get events.events.k8s.io \
      -o jsonpath='{range .items[*]}{.regarding.uid}{"\t"}{.reason}{"\t"}{.reportingController}{"\n"}{end}')"
    if grep -Fxq "$pod_uid"$'\tScheduled\t'"$scheduler" <<<"$events"; then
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

# No GPU plugin is installed. An upstream resource rejection proves that the
# profile is running and that a GPU request cannot slip through on a CPU node.
kubectl -n "$namespace" create -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: unavailable-gpu
spec:
  schedulerName: atlas
  containers:
    - name: pause
      image: registry.k8s.io/pause:3.10
      resources:
        limits:
          nvidia.com/gpu: 1
YAML
kubectl -n "$namespace" wait pod/unavailable-gpu \
  --for='jsonpath={.status.conditions[?(@.type=="PodScheduled")].reason}=Unschedulable' --timeout=90s
message="$(kubectl -n "$namespace" get pod/unavailable-gpu \
  -o jsonpath='{.status.conditions[?(@.type=="PodScheduled")].message}')"
grep -F 'Insufficient nvidia.com/gpu' <<<"$message"
test -z "$(kubectl -n "$namespace" get pod/unavailable-gpu -o jsonpath='{.spec.nodeName}')"
