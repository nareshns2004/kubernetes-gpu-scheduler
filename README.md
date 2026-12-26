# Atlas GPU Scheduler

Atlas is a Kubernetes Scheduling Framework project for placing whole NVIDIA GPU workloads on heterogeneous clusters. It asks whether topology-aware placement can leave enough capacity for larger jobs while keeping scheduling overhead within a fixed budget.

**Current milestone · Phase 0 — Upstream baseline**

The scheduler wrapper and Helm chart are in place. Cloud builds and kind tests are pending. GPU topology filtering and scoring remain disabled.

[Milestones](#milestones) · [Phase 0 checklist](#phase-0-checklist) · [Benchmark targets](#benchmark-targets) · [Getting started](#run-the-upstream-baseline-in-a-cloud-workspace)

## Milestones

| Milestone | Status | Completion criteria |
| --- | --- | --- |
| **0 · Upstream baseline** | 🟡 **In progress** | Verify the build and both scheduler profiles in kind. |
| 1 · Topology filtering | ⚪ Planned | Reject stale or mismatched inventory and place a simulated GPU workload. |
| 2 · Placement scoring | ⚪ Planned | Compare fragmentation and latency against upstream defaults and MostAllocated using identical traces. |
| 3 · Gang admission | ⚪ Planned | Recover reservations after timeouts, cancellations, failed binds and leader restarts. |
| 4 · Fairness and scale | ⚪ Planned | Measure tenant GPU usage, wait times, throughput and scheduling latency under load. |
| 5 · Release validation | ⚪ Planned | Verify installation and rollback, complete the security review and publish a reproducible demo. |

The **placement MVP** covers Phases 0–2. The [phase tracker](docs/phase-tracker.md) records the evidence required for each milestone and the [implementation plan](docs/implementation-plan.md) describes the work.

### Phase 0 checklist

- [x] Add the [Go scheduler wrapper](cmd/atlas-scheduler/main.go) and [Helm chart](deploy/helm/atlas).
- [x] Generate the [topology API](api/v1alpha1) and verify schema consistency offline.
- [x] Add [integration tests](test/integration) and the [cloud workflow](.github/workflows/cloud-smoke.yaml).
- [ ] Review and commit the resolved Go dependencies and verify the scheduler image digest.
- [ ] Pass cloud lint, unit tests, race checks, build and schema regeneration.
- [ ] Verify both scheduler profiles, GPU rejection and API validation in kind.

## Architecture

Workloads opt in with `schedulerName: atlas` and request GPUs through `nvidia.com/gpu`. Atlas will retain upstream resource, taint, affinity, and volume checks. The topology filter will use controller-verified node capabilities for requested GPU models and fabric domains. Scoring will use capacity from the scheduler cache, including assumed pods, to favor placements that preserve capacity for future jobs.

The kubelet and NVIDIA device plugin own GPU allocation. Atlas evaluates node-level capabilities. Missing or stale inventory fails a hard topology requirement. Gang admission and tenant fairness follow the placement MVP.

## Baseline test coverage

| Check | Evidence |
| --- | --- |
| Scheduler isolation | Bind one pod per profile and match the Scheduled event to both the pod UID and reporting scheduler. |
| GPU feasibility | On CPU-only kind, require an unbound Atlas pod with an explicit insufficient GPU diagnosis. |
| API ownership | Verify that ordinary writes discard status and the status endpoint accepts a valid inventory update. |
| Inventory integrity | Reject node renames, duplicate model keys and nonpositive GPU counts at the API server. |
| Wrapper parity | Repeat the scheduling cases with the upstream image and a locally built Atlas image on the same cluster. |

The [API schema](api/v1alpha1/topology.json) drives the Go wire types and cluster-scoped CRD. Run `make generate` after editing it. For an offline consistency check with Python 3, PyYAML and gofmt, run `python3 hack/check-contract.py`. The generated structs support JSON round trips. Typed clients and reconciliation belong to Phase 1.

## Benchmark targets

| Metric | Proposed target | Current result |
| --- | --- | --- |
| Placement correctness | Zero hard-constraint violations across 10,000 synthetic decisions and integration fault cases | Pending |
| Fragmentation | At least 20% relative reduction against the default scheduler on the preregistered trace | Pending |
| Scheduling attempt latency | p95 at or below 100 ms at 100 nodes with a 4 vCPU scheduler budget | Pending |

Comparisons use matched workload arrivals, seeds, runtimes, and resource budgets. Reports will include binding throughput, queue delay, completed jobs, and the cost of each policy change alongside the headline metrics. Simulated GPU allocation and hardware measurements will be reported with their respective environments. See the [measurement contract](docs/design.md#7-measurement-contract) and [benchmark protocol](docs/design.md#14-benchmark-execution-and-release-evidence).

## Run the upstream baseline in a cloud workspace

Use Go 1.25.x, Python 3, Docker with cgroup v2, kind v0.31.0, kubectl v1.35.0, and Helm 3. The smoke test targets an isolated kind cluster and checks that both the `atlas` and `default-scheduler` profiles bind a test pod. The chart supports overriding the scheduler image with a digest through `image.digest`. This baseline uses the matching upstream scheduler image tag.

```sh
set -e
make deps
make generate lint test race build
make kind-up
trap 'make kind-down' EXIT
bash test/integration/schema.sh
make smoke
make smoke-wrapper
```

Use a fresh disposable cluster. The schema test creates cluster-scoped resources that persist until teardown. Review the resolved go.mod and go.sum from the CI artifact before accepting the dependency graph.

The smoke test waits for Atlas to acquire its Lease, then checks that each pod is bound and that its scheduling event identifies the expected scheduler. On failure it prints the Lease, pod details, namespace events, and scheduler logs. Run `make kind-down` after a smoke failure as well.

## Project documentation

- [Engineering charter](docs/design.md) covers the workload contract, algorithms, architecture, invariants, and risks.
- [Cloud implementation plan](docs/implementation-plan.md) covers the Phase 0 gate and Phase 1 acceptance checklist.
- [Phase tracker](docs/phase-tracker.md) gives each phase a place to record inputs, approvals, and exit evidence.
- [Benchmark scaffold](benchmarks/README.md) maps out fixtures, replay, analysis, and scale testing. Use the [run record template](docs/benchmarks/run-template.md) to record measurements.
- [Architecture decision drafts](docs/adr/README.md) track the choices and open questions for each phase.
- [Operational runbook draft](docs/runbook.md) outlines readiness, diagnostics, and rollback.
- [Contributing](CONTRIBUTING.md) explains how to propose changes and document evidence.

## License

Atlas is licensed under the [Apache License, Version 2.0](LICENSE).
