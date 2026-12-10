# Atlas implementation plan

The repository includes the planning documents, upstream baseline Helm chart, topology CRD draft, and a cloud smoke workflow. [Design](design.md) is the engineering specification. Run cluster and benchmark validation in the cloud.

## Prepare the cloud workspace

1. Use the Atlas repository in the cloud. The smoke workflow provisions a two-node kind cluster and checks both scheduler profiles.
2. Add `go.mod` and `go.sum` for the custom scheduler wrapper and verify dependency licensing. The legacy `.gitignore` excludes `*.mod`, so add an exception for `/go.mod` in the Atlas checkout.
3. Confirm the Kubernetes minor, exact patch, Go toolchain, and matching kind release. Kubernetes 1.35 with Go 1.25 is a candidate line. Verify upstream support timing, exact module directives, and the kind image digest at implementation time. Pin the matching staging modules to the selected Kubernetes patch and record the resolved dependencies. [Kubernetes release support](https://kubernetes.io/releases/), [kind releases](https://github.com/kubernetes-sigs/kind/releases).

## Phase 0 deliverables

| Directory | First deliverable |
| --- | --- |
| `cmd/atlas-scheduler`, `internal/scheduler` | Entrypoint using the upstream scheduler command. Configure the `atlas` profile with upstream defaults and a distinct Lease. Keep custom plugins disabled. |
| `cmd/topology-controller`, `internal/inventory` | Controller entrypoint boundary and topology snapshot reader contract. Keep reconciliation disabled until Phase 1. |
| `api/v1alpha1`, `config/crd` | Draft API types and generated CRDs with validation, status subresources, documented status writer ownership, and sample resources. |
| `internal/policy`, `internal/metrics` | Pure policy boundary and metrics ownership. Use upstream scheduler metrics for the baseline. |
| `deploy/helm/atlas` | Baseline scheduler chart with profile config, dedicated service account, reviewed RBAC, probes, and a digested image for cloud verification. |
| `hack`, `test/integration` | Pinned kind configuration and smoke script. Wait for Atlas readiness, submit an ordinary pod with `schedulerName: atlas`, verify binding and an Atlas scheduling event, and check ordinary default-profile scheduling independently. Use an isolated cluster context and capture diagnostics before teardown on failure. |
| `.github/workflows` | Cloud CI for formatting, vet, tests, race tests, builds, generated schema diff, Helm lint, dependency scanning, and the kind smoke test. |
| `test/e2e`, `benchmarks`, `docs/benchmarks` | Future workload scenarios, harness, and reproducibility artifacts. Phase 0 supplies a `bench` target that reports it is unimplemented. |
| `internal/gang`, `internal/queue` | Design notes only. Implementation belongs to Phases 3 and 4 respectively. |

The Phase 0 gate requires a clean cloud checkout with a resolved and pinned dependency graph, reproducible schemas, passing CI and a successful named-scheduler bind with the baseline Helm deployment. Record commands, exit statuses, pinned versions and digests, and any remaining blockers. Obtain approval before beginning Phase 1.

## Phase 1 acceptance checklist

- [ ] The inventory controller records trusted capabilities against the observed node UID and handles node deletion and name reuse.
- [ ] The Atlas Filter validates the workload constraints, accepts fresh verified matches, and rejects stale, unknown, mismatched or wrong-UID inventory for hard requirements.
- [ ] The scheduler starts scheduling after its required cache is synced. Integration tests exercise the real Filter hook and preserve upstream resource, taint, affinity and volume checks.
- [ ] A GPU-requesting pod binds via Atlas in kind with mocked extended resources. Equivalent upstream baseline workloads run with the same resource requests and standard constraints.
- [ ] Results and limitations are recorded and reviewed before Phase 2.

## Later gates

Phase 2 adds pure scoring, deterministic replay and fragmentation comparisons. Phase 3 adds bounded gang admission and cleanup. Phase 4 adds fairness and scale experiments. Phase 5 covers operational release checks and optional funded GPU validation. Follow the thresholds and experiment methodology in the design.

Use [the benchmark and release protocol](design.md#14-benchmark-execution-and-release-evidence) to plan the MVP evidence package. Freeze the comparison matrix and workload seeds before the first comparative run.


## Feature backlog after the baseline

| Feature | Implementation boundary | Acceptance evidence |
| --- | --- | --- |
| Trusted topology | Reconcile node UID and observed capabilities to CRD status. Keep a bounded, informer-backed snapshot in the scheduler. | Stale data and replaced nodes fail hard constraints. Status writes are limited to the controller identity. |
| Placement decisions | Parse GPU workload requirements once per attempt. Score feasible GPU nodes by packing, fabric and scarcity. | Deterministic replay matches the live adapter on fixed fixtures. Compare default, MostAllocated and Atlas across paired seeds. |
| Decision visibility | Publish bounded metrics for inventory age and scheduling outcomes. Include sampled score components in debug logs. | Operators can distinguish cold caches, infeasible GPU shapes, and binding errors from the dashboard and events. |
| Multi-pod admission | Add Reserve and Permit with bounded waits and workload ownership validation. | Timeout, partial bind, pod deletion and leader restart cases leave no leaked assumptions. |
| Tenant fairness | Add group-level quotas and aging after gang recovery is reliable. | Report normalized GPU-seconds, longest feasible wait, throughput and infeasible workloads separately. |
