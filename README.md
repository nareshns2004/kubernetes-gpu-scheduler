# Atlas GPU Scheduler

Atlas is a Kubernetes Scheduling Framework project for placing whole NVIDIA GPU workloads on heterogeneous clusters. It asks whether topology-aware placement can leave enough capacity for larger jobs while keeping scheduling overhead within a fixed budget.

**Status** · Phase 0 scaffold. The upstream baseline chart and cloud smoke workflow are available. Cloud validation, the custom scheduler binary, and benchmark results are pending.

## Architecture

Workloads opt in with `schedulerName: atlas` and request GPUs through `nvidia.com/gpu`. Atlas will retain upstream resource, taint, affinity, and volume checks. The topology filter will use controller-verified node capabilities for requested GPU models and fabric domains. Scoring will use capacity from the scheduler cache, including assumed pods, to favor placements that preserve capacity for future jobs.

The kubelet and NVIDIA device plugin own GPU allocation. Atlas evaluates node-level capabilities. Missing or stale inventory fails a hard topology requirement. Gang admission and tenant fairness follow the placement MVP.

## Roadmap

| Phase | Features | Status | Exit evidence |
| --- | --- | --- | --- |
| 0 · Upstream baseline | Named scheduler, pinned Go and Kubernetes dependencies, draft topology API, Helm chart and cloud CI | Scaffold in place. Wrapper, dependency pins and cloud verification pending. | Both scheduler paths bind in kind. Lint, tests, race checks, build and schema generation pass in the cloud. |
| 1 · Topology inventory and filtering | Trusted inventory controller, informer cache, hard GPU model and fabric constraints | Planned | Reject stale, unknown and wrong-node-UID inventory. Bind a mocked GPU workload in kind and compare with upstream scheduling. |
| 2 · Placement scoring | Packing, fabric preference, model scarcity and deterministic replay | Planned | Publish paired fragmentation and latency results against upstream defaults and MostAllocated. |
| 3 · Gang admission | Bounded Reserve and Permit, workload membership and partial-bind reconciliation | Planned | Verify reservation cleanup after timeout, cancellation, failed binds and leader restart. |
| 4 · Fairness and scale | Tenant quotas and aging, bounded metrics, fault injection and scale harness | Planned | Report normalized GPU-seconds, maximum feasible wait, throughput and scheduling latency. |
| 5 · Release validation | Helm install and rollback, security review, reproducible demo and optional real-GPU validation | Planned | Reproduce the release checks and publish the report, demo and any measured hardware results. |

Record inputs, decisions, and verification results in the [phase tracker](docs/phase-tracker.md). Review the exit evidence and approve the next phase before beginning its implementation.

## Repository scaffold

| Paths | What is in place |
| --- | --- |
| `cmd/`, `internal/` | Scheduler and controller entry-point directories and ownership notes for inventory, scheduler adapters, policy, gang admission, queues and metrics. |
| `api/v1alpha1/`, `config/` | API contract notes, draft GPUNodeTopology CRD and a sample resource. |
| `deploy/helm/atlas/`, `hack/`, `.github/workflows/` | Upstream baseline chart, kind configuration and cloud smoke workflow. |
| `test/`, `benchmarks/`, `docs/` | Named-scheduler smoke script, future test scenarios, benchmark directories, ADR drafts and records to fill in. |

The directory scaffold covers all six phases. The Go entry points, `go.mod`, `go.sum`, generated API code and full Go CI checks are pending Phase 0 work. Later phases have documented locations for their source, tests and data.

## Benchmark targets

| Metric | Proposed target | Current result |
| --- | --- | --- |
| Placement correctness | Zero hard-constraint violations across 10,000 synthetic decisions and integration fault cases | Pending |
| Fragmentation | At least 20% relative reduction against the default scheduler on the preregistered trace | Pending |
| Scheduling attempt latency | p95 at or below 100 ms at 100 nodes with a 4 vCPU scheduler budget | Pending |

Comparisons use matched workload arrivals, seeds, runtimes, and resource budgets. Reports will include binding throughput, queue delay, completed jobs, and the cost of each policy change alongside the headline metrics. Simulated GPU allocation and hardware measurements will be reported with their respective environments. See the [measurement contract](docs/design.md#7-measurement-contract) and [benchmark protocol](docs/design.md#14-benchmark-execution-and-release-evidence).

## Run the upstream baseline in a cloud workspace

Use Docker with cgroup v2, kind v0.31.0, kubectl v1.35.0, and Helm 3. The smoke test targets an isolated kind cluster and checks that both the `atlas` and `default-scheduler` profiles bind a test pod. The chart supports overriding the scheduler image with a digest through `image.digest`. This baseline uses the matching upstream scheduler image tag.

```sh
make lint
make kind-up
make smoke
make kind-down
```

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
