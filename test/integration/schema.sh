#!/usr/bin/env bash
# Only run on the disposable CI cluster. The CRD is cluster-scoped.
set -euo pipefail
export KUBECONFIG
KUBECONFIG="$(mktemp)"
trap 'rm -f "$KUBECONFIG"' EXIT
kind get kubeconfig --name "${KIND_CLUSTER:-atlas-smoke}" >"$KUBECONFIG"
kubectl create -f config/crd/
kubectl wait --for=condition=Established crd/gpunodetopologies.atlas.io --timeout=60s
kubectl create -f config/samples/gpunodetopology.yaml
resource=gpunodetopologies.atlas.io/example-gpu-node

reject() {
  local expected="$1" output
  shift
  if output="$(kubectl patch "$resource" --type=merge --dry-run=server "$@" 2>&1)"; then
    echo "Unexpected acceptance: $output" >&2
    exit 1
  fi
  grep -F "$expected" <<<"$output"
}

reject 'nodeName is immutable' -p '{"spec":{"nodeName":"replacement"}}'
reject 'count' --subresource=status -p '{"status":{"gpuModels":[{"model":"A100","count":0}]}}'
reject 'Duplicate value' --subresource=status -p '{"status":{"gpuModels":[{"model":"A100","count":1},{"model":"A100","count":2}]}}'

patch='{"status":{"nodeUID":"fixture","gpuModels":[{"model":"A100","count":2}]}}'
kubectl patch "$resource" --type=merge -p "$patch"
test -z "$(kubectl get "$resource" -o jsonpath='{.status.nodeUID}')"
kubectl patch "$resource" --type=merge --subresource=status -p "$patch"
test "$(kubectl get "$resource" -o jsonpath='{.status.gpuModels[0].count}')" = 2
