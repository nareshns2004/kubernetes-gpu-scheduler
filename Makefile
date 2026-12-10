KIND_CLUSTER ?= atlas-smoke
KIND_NODE_IMAGE := kindest/node:v1.35.0@sha256:452d707d4862f52530247495d180205e029056831160e22870e37e3f6c1ac31f

.PHONY: lint kind-up smoke kind-down bench

lint:
	bash -n test/integration/named-scheduler.sh
	helm lint deploy/helm/atlas

kind-up:
	kind create cluster --name "$(KIND_CLUSTER)" --image "$(KIND_NODE_IMAGE)" --config hack/kind.yaml --wait 120s

smoke:
	KIND_CLUSTER="$(KIND_CLUSTER)" bash test/integration/named-scheduler.sh

kind-down:
	kind delete cluster --name "$(KIND_CLUSTER)"

bench:
	@echo 'Atlas benchmark harness is unimplemented.' >&2
	@exit 1
