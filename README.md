# Atlas GPU Scheduler

Atlas is a Kubernetes Scheduling Framework project for placing whole NVIDIA GPU workloads on heterogeneous clusters. It asks whether topology-aware placement can leave enough capacity for larger jobs while keeping scheduling overhead within a fixed budget.

**Status** · Phase 0 scaffold. The upstream baseline chart and cloud smoke workflow are available. Cloud validation, the custom scheduler binary, and benchmark results are pending.

## Architecture

Workloads opt in with `schedulerName: atlas` and request GPUs through `nvidia.com/gpu`. Atlas will retain upstream resource, taint, affinity, and volume checks. The topology filter will use controller-verified node capabilities for requested GPU models and fabric domains. Scoring will use capacity from the scheduler cache, including assumed pods, to favor placements that preserve capacity for future jobs.

The kubelet and NVIDIA device plugin own GPU allocation. Atlas evaluates node-level capabilities. Missing or stale inventory fails a hard topology requirement. Gang admission and tenant fairness follow the placement MVP.

## Milestones

| Phase | Deliverable | Exit evidence |
| --- | --- | --- |
| 0 | Upstream scheduler baseline, pinned dependencies, API drafts, Helm and CI | An ordinary pod binds via the named scheduler in kind |
| 1 | Inventory controller and topology filter | Fresh, stale, and unknown inventory tests and a GPU-requesting pod bound in kind using mocked resources |
| 2 | Fragmentation-aware scoring and deterministic replay | Paired benchmarks against upstream defaults and MostAllocated, with raw data and an analysis of trade-offs |
| 3–5 | Gang admission, fairness, scale tests, and release validation | Timeout and partial-bind recovery, fairness and latency evidence, install and rollback instructions, and optional hardware validation |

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

Run `make kind-down` after a smoke failure as well. The smoke script prints scheduler logs and Kubernetes events on failure.

## Project documentation

- [Engineering charter](docs/design.md) covers the workload contract, algorithms, architecture, invariants, and risks.
- [Cloud implementation plan](docs/implementation-plan.md) covers the Phase 0 gate and Phase 1 acceptance checklist.
- [Architecture decision drafts](docs/adr/README.md) track the choices and open questions for each phase.
- [Operational runbook draft](docs/runbook.md) outlines readiness, diagnostics, and rollback.
- [Contributing](CONTRIBUTING.md) explains how to propose changes and document evidence.

## License

Atlas is licensed under the [Apache License, Version 2.0](LICENSE).
