# Atlas: Kubernetes GPU Scheduler
Engineering charter and implementation specification | v0.2 | Planning and repository scaffold

Atlas investigates whether a Kubernetes Scheduling Framework plugin can preserve capacity for larger whole-GPU jobs on heterogeneous clusters while keeping scheduling overhead within a fixed budget. The MVP delivers trusted node-level inventory, a topology filter, fragmentation-aware scoring, and a reproducible comparison with upstream scheduling. The Phase 0 wrapper and API contract are under development. Benchmark results and cloud validation are pending.

## 1. Mission and success criteria
Build an independently deployable Kubernetes Scheduling Framework plugin suite that improves whole-GPU workload placement under heterogeneous capacity and distributed-job demand. The primary research question is whether topology-aware, fragmentation-aware placement improves job completion and usable capacity without unacceptable scheduling overhead or starvation. Target users are AI platform operators running training and inference on shared clusters. The hiring signal is a defensible design, working code, failure tests and reproducible evidence—not a claim of production deployment.

Primary deliverables: Go scheduler binary, topology inventory controller, optional gang admission module, Helm deployment, synthetic cluster harness, real-GPU validation where available, benchmark report, architecture decisions, operational runbook and recorded demo. Release under Apache-2.0 if dependencies permit. One engineer owns the work; estimated 10–12 weeks at 10–15 hours/week, subject to hardware and integration complexity.

## 2. Scope and boundaries
MVP: whole NVIDIA GPUs exposed as nvidia.com/gpu; single cluster; heterogeneous GPU models; explicit model and fabric-domain constraints; node-level topology preference; fragmentation-aware scoring; ordinary Kubernetes pod binding; scheduler metrics and deterministic replay. Support single-pod inference and multi-pod training placement. Preserve default Kubernetes resource, taint, affinity and volume filters. No direct device assignment: the device plugin and kubelet own allocation. A node-level score cannot guarantee a particular NVLink-connected GPU subset; advertise only verified node-wide properties. Unknown topology must not satisfy a hard requirement.

Phase 1 handles stale inventory. Phase 3 adds bounded gang coordination for explicitly opted-in jobs and gang restart recovery. Phase 4 adds namespace-level GPU admission fairness. Gang admission is not atomic multi-pod binding or guaranteed simultaneous startup. Partial binds require reconciliation and an explicit workload-owner cleanup contract. Do not implement a second general-purpose cluster scheduler, custom CUDA kernels, autoscaling, cross-cluster scheduling, billing, GPU virtualization, MIG, time slicing, preemption or a replacement device plugin. DRA-based device-level placement is a future ADR, not an MVP promise.

## 3. Architecture and ownership
```text
Training Job / Inference Pod (schedulerName: atlas)
                  |
           Kubernetes API
                  |
      Scheduler cache + framework
      Filter -> Score -> Reserve -> Permit -> Bind
         ^                  |          |
         |                  +-- gang coordinator (phase 3)
   topology informer                  |
         ^                      workload controller
   GPUNodeTopology CRD                |
         ^                            v
   inventory controller         kubelet / device plugin
         ^                            |
   NFD / GPU discovery               GPUs

   Metrics -> Prometheus -> Grafana / benchmark report
```
Use upstream kube-scheduler framework, not a hand-written binding loop. Pin one supported Kubernetes minor and matching Go/module versions after checking upstream compatibility; document exact versions and image digests. Use client-go informers and generated typed clients or controller-runtime for inventory reconciliation. Keep scheduler policy pure Go and independent of Kubernetes adapters. Run scheduler under a distinct name; default workloads remain unaffected. One active leader via Lease; standby optional. API server is durable truth; caches and reservations are derived, never an independent source of capacity.

## 4. Interfaces and data model
GPUNodeTopology (cluster-scoped, atlas.io/v1alpha1): spec.nodeName; status.nodeUID, observedAt, conditions, GPU model/count, fabric domain, NUMA summary, link capability, source and schema version. Inventory reports capability, not authoritative free GPU count. Reconcile node deletion/UID replacement; reject stale data for hard constraints (initial TTL 60s, configurable). Use trusted controller-written status and RBAC; workload annotations cannot alter inventory. Derive free capacity from framework NodeInfo requested/allocatable resources, including assumed pods. Do not subtract reservations twice.

Pod contract: schedulerName atlas; standard GPU integer request/limit; optional atlas.io/gpu-model and atlas.io/fabric-domain hard constraints; optional atlas.io/prefer-fast-fabric soft preference. Validate supported keys and values; invalid requests fail visibly. Phase 3 GPUWorkload (namespaced): spec.minMembers, queue, timeoutSeconds, owner reference contract; status conditions, observedGeneration, admittedMembers and reason. Membership by workload UID and validated owner/namespace, not arbitrary label alone. Initially homogeneous members and immutable membership after admission. Define API schema, examples, validation, versioning and status writer ownership before implementation.

## 5. Scheduling policy and algorithms
PreFilter parses requirements into immutable CycleState. Filter checks fresh inventory for requested hard capabilities; rely on default NodeResourcesFit for capacity. PreScore snapshots topology and policy inputs; Score computes normalized integer 0–100; deterministic ties in pure-policy tests, upstream tie handling in integration. Proposed score = 0.50 * packing + 0.35 * topology + 0.15 * scarcity. Packing = 100 * (used + request)/capacity for feasible GPU nodes; topology = 100 for verified preferred fabric, 0 for mismatch/unknown (neutral when no preference); scarcity = 100 for least-specialized eligible model, 0 for protected premium class when not required. Model classes configurable; weights sum to one. Avoid packing non-GPU pods via this policy. This heuristic is a hypothesis: compare with spread and best-fit, and test adversarial mixes; do not claim global optimality. Complexity O(N) candidate scoring, O(1) per node for precomputed summaries; no API calls on hot path. Record score components at sampled debug level.

Phase 3 Reserve tracks gang member assumptions by pod UID under mutex; Unreserve idempotently removes state. Permit waits until minMembers are reserved, then allows waiting members; timeout rejects waiting members and releases assumptions through framework lifecycle. Never hold locks across API or framework callbacks. Handle the race between current Permit and registration of waiting pods; test interleavings explicitly. Bounded waiting (initial 30s), bounded group size, backoff and cleanup on deletion. Rebuild from bound pods and workload status after leader restart; in-flight assumptions are not durable. Controller detects partial binding and marks failure or deletes only explicitly owned retryable pods under documented policy. Phase 4 fairness starts with admission quotas and aging at group level; no unsupported claim of DRF or strict fairness. Define service order and maximum wait under feasible sustained load; infeasible jobs are separately reported.

## 6. Correctness, reliability and security
Invariants: no binding to a node failing hard constraints at scheduling snapshot; no policy-induced GPU overcommit; no duplicate reservation per pod UID; no leaked reservation after rejection/timeout; no cross-namespace gang membership; no mutation of unrelated workloads. Kubernetes concurrent state changes can still cause kubelet admission failure; observe and reconcile rather than claiming transactional guarantees. Fail closed for required topology; fail open with neutral score for optional preference. Use bounded informer sync and readiness; do not schedule before required caches sync. Retry transient API errors with jittered backoff; use resourceVersion conflict handling for status updates. Test node deletion, inventory staleness, API outage, bind failure, pod cancellation, scheduler restart and leader failover.

Least-privilege service accounts separated for scheduler and controller; inventory status write restricted; no privileged containers except externally managed discovery components where required. Non-root images, read-only root filesystem where feasible, dependency scanning, SBOM, pinned dependencies and secret-free logs. Threat model: forged labels, tenant membership spoofing, excessive pending jobs and malicious metric cardinality. Limit group size and queue depth; avoid pod UID labels in metrics. Document trust in cluster administrators and discovery source.

## 7. Measurement contract
All numbers below are proposed acceptance targets, not observed results. Freeze workload seeds and thresholds before comparative runs. Report failures and confidence intervals; no fabricated hardware results.

| Metric | Definition / proposed gate |
|---|---|
| Placement correctness | 0 violations across 10,000 synthetic decisions and integration fault cases |
| Scheduling latency | p95 scheduling attempt <= 100 ms at 100 nodes; <= 250 ms at 500 nodes, fixed 4 vCPU scheduler budget |
| Plugin overhead | p95 added Filter/Score time <= 20 ms at 100 nodes; compare same scheduler configuration |
| Throughput | >= 50 successful bindings/s at 100 simulated nodes under feasible load; report API bottlenecks |
| Fragmentation | stranded free GPUs for a specified pending job shape / total free GPUs; >= 20% relative reduction on preregistered fragmentation trace vs default |
| Allocation utilization | allocated GPU-seconds / allocatable GPU-seconds; target +10 percentage points on mixed trace; not actual SM utilization |
| Queue delay | submit to first bind; gang submit to last member bind; report p50/p95/p99 and censored jobs |
| Gang reliability | 0 leaked reservations in 100 timeout/cancellation tests; report partial binds separately |
| Fairness | Jain index of normalized GPU-seconds across equal-demand tenants >= 0.90 in feasible steady-state test; report max wait and demand |
| Recovery | readiness and scheduling resumption <= 30s after leader kill with healthy API; report actual lease settings |
| Real GPU performance | NCCL all-reduce bandwidth, training step time and DCGM GPU utilization; exploratory, no target until hardware baseline |

Benchmark methodology: default scheduler with same resource requests and standard constraints; second baseline upstream NodeResourcesFit MostAllocated; ablations packing-only, topology-only, full policy; gang comparisons against equivalent admission semantics (e.g. an existing gang scheduler if feasible). Compare identical arrivals, durations, seeds, node capacities and constraints; distinguish topology-aware policy benefit from extra information. Use 10 seeds, paired runs, warmup, 5 repeated runs for latency microbenchmarks, median and bootstrap 95% intervals across independent runs. Record scheduler CPU/RSS, API QPS, errors, queue depth and unsuccessful jobs. Publish raw CSV/JSON, scripts, commit SHA, config, hardware, Kubernetes version and limitations. Avoid coordinated omission by recording submission timestamps independently of scheduler progress.

## 8. Experiment matrix and environments
Local kind cluster (3–5 nodes): mocked extended resources via a test device plugin, synthetic topology, no actual CUDA. Validate lifecycle, CRDs, RBAC, scheduler integration and failures. For scale use a simulator or KWOK with 100/500/1000 nodes, 4/8 GPUs per node, 1,000–10,000 pod arrivals; validate simulator assumptions against kind. Traces: homogeneous 1-GPU inference; mixed 1/2/4/8-GPU jobs; heterogeneous models; burst arrivals; 4- and 8-member gangs; stale topology and node loss; equal-demand tenants; adversarial starvation. Sweep offered load 50/75/90/110% of modeled capacity. Simulated runtime is controlled by harness, not real GPU execution. Real validation optional but important: two GPU nodes with documented interconnect, run NCCL tests and small PyTorch distributed workload; compare same GPU model and network configuration. If only one GPU is available, validate device allocation and metrics, explicitly defer cross-node performance claims. Set a cloud spending cap before provisioning; default to local simulation.

## 9. Delivery plan and gates
| Phase | Deliverable and exit gate |
|---|---|
| 0 / week 1 | ADRs, repository skeleton, pinned toolchain, CI, API contracts, kind smoke test; no scheduling policy implemented |
| 1 / weeks 2–3 | Inventory controller and Filter; fresh/stale/unknown tests; baseline scheduler comparison; GPU pod binds in kind |
| 2 / weeks 4–5 | Pure scoring policy, framework adapter, deterministic replay; unit/property/race tests; fragmentation baseline |
| 3 / weeks 6–7 | Gang Reserve/Permit and workload reconciliation; timeout, partial bind, restart tests; defer if MVP unstable |
| 4 / weeks 8–9 | Fairness, observability, failure injection, scale harness; publish raw metrics and ablations |
| 5 / weeks 10–12 | Real GPU validation if funded, security review, Helm install/rollback, report, demo, tagged release |

Each phase: design note, small PRs, tests, measured result, review and retrospective. Stop adding features if correctness gates fail. MVP release after phase 2 is acceptable; gang and fairness are separately labeled experimental until their gates pass. Definition of done: clean checkout builds, CI passes, documented install/uninstall, no known critical security defects, reproducible benchmark command, results with limitations, and one end-to-end demo.

## 10. Repository contract
```text
atlas-gpu-scheduler/
  AGENTS.md                 # Codex rules and phase boundaries
  README.md                 # quickstart, status, architecture, results links
  docs/design.md            # this specification
  docs/adr/                 # framework, inventory, scoring, gang semantics
  docs/runbook.md           # deploy, debug, rollback, failure recovery
  docs/benchmarks/          # methodology, reports, raw artifact manifest
  cmd/atlas-scheduler/      # framework registration and startup
  cmd/topology-controller/ # reconciliation entrypoint
  api/v1alpha1/             # types and generated code
  internal/policy/          # pure scoring and feasibility helpers
  internal/inventory/       # topology snapshots, freshness, adapters
  internal/scheduler/       # framework plugins and CycleState
  internal/gang/            # phase 3 only; contract before implementation
  internal/queue/           # phase 4 only
  internal/metrics/         # bounded-cardinality instruments
  config/crd/               # generated schemas
  deploy/helm/atlas/        # chart, RBAC, config, probes
  test/integration/         # real API / kind lifecycle
  test/e2e/                 # workload and fault scenarios
  benchmarks/               # generators, replay, analysis, fixtures
  hack/                     # reproducible local setup
  .github/workflows/        # lint, test, build, security
  Makefile, go.mod, go.sum, LICENSE
```
Dependency direction: cmd -> adapters -> pure policy; policy must not import Kubernetes or controller packages. Inventory and gang communicate through explicit interfaces; no global mutable state. Generated files reproducible. CI: gofmt, go vet, go test ./..., go test -race ./..., build, schema generation diff, Helm lint, kind smoke; target >=80% coverage for pure policy and gang state machine, not repository-wide vanity coverage. Fuzz score bounds and malformed inputs; property-test monotonic packing and invariants. Integration tests must exercise actual framework hooks, not only mocks.

## 11. Operational and hiring evidence
Expose scheduling attempts/outcomes, plugin duration, pending groups, reservation count, inventory age, timeout and reconciliation errors. Use upstream scheduler metrics where available; custom metric names prefixed atlas_. Dashboards: latency percentiles, throughput, allocation, fragmentation, queue wait, failures and scheduler CPU/RSS. Alert on stale inventory, repeated binding errors and reservations persisting beyond timeout. Runbook: check schedulerName, events, resource availability, inventory conditions, logs and metrics; rollback by disabling opt-in submissions and draining pending groups, then restore default schedulerName on recreated pods. Never silently rewrite existing pod specs.

The portfolio landing page shows the problem, architecture, measured results with baseline and environment, a trade-off, a reproduction command, and limitations. The MVP demo replays one mixed trace with the upstream baseline and Atlas, then shows how Atlas handles stale inventory. After the gang gate passes, add a timeout and cleanup demo. Include ADRs explaining why framework plugins instead of a new scheduler, why node-level vs device-level topology, and why gang semantics are bounded. Interview narrative: explain cache consistency, complexity, contention, failure semantics, metric definitions and what did not improve. Resume claims must use measured values only. Production-oriented is not production-proven.

## 12. Risks and references
Major risks: framework version churn (pin modules); topology claims exceed device allocation control (node-only contract); gang deadlocks (bounded timeout and fault tests); simulator optimism (kind and hardware cross-check); over-scoping (MVP release gate); cloud cost (explicit cap). Open decisions: Kubernetes minor, hardware budget, exact discovery source, gang owner cleanup policy, comparison scheduler and trace parameters. Resolve in ADRs before relevant phase. References to consult during implementation: https://kubernetes.io/docs/concepts/scheduling-eviction/scheduling-framework/ ; https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/device-plugins/ ; https://github.com/kubernetes-sigs/scheduler-plugins ; https://github.com/kubernetes-sigs/kwok ; https://github.com/NVIDIA/k8s-device-plugin ; https://github.com/NVIDIA/nccl-tests ; https://github.com/NVIDIA/dcgm-exporter . These are starting points, not a verified compatibility matrix.

## 13. Codex bootstrap instructions
Use this document as the source of truth. Implement Phase 0 only. First inspect the existing repository, report conflicts and propose a file plan. If empty, initialize the repository layout above. Select and justify compatible Kubernetes and Go versions using upstream documentation and actual module resolution; do not invent versions. Create AGENTS.md containing the scope, dependency direction, invariants, phase gates, test commands and prohibition on implementing future phases without explicit approval. Copy this design into docs/design.md. Create ADR drafts with unresolved decisions marked. Scaffold commands and interfaces only; use explicit NotImplemented errors or disabled features, never fake successful scheduling or benchmark output. Register no incomplete plugin in the default runnable profile. Provide a baseline upstream scheduler smoke configuration and a kind test proving the named scheduler can bind an ordinary test pod. Create CRD schema drafts, Helm skeleton, CI and Makefile targets: build, test, race, lint, generate, kind-up, smoke, kind-down, bench (bench must clearly report unimplemented until ready). Keep future gang/queue packages as documentation or minimal interfaces, not speculative implementation. Do not provision cloud resources, require real GPUs, commit credentials, overwrite existing files without review, or install system packages without approval. Run available checks; report exact commands, exit status, skipped checks and blockers. Deliver a tree, dependency choices, architectural boundaries, acceptance checklist, and proposed Phase 1 tasks. Stop after Phase 0; wait for approval before implementing policy. For every subsequent phase, read AGENTS.md and the design, propose a bounded change, implement tests and code, run checks, update ADRs and report actual results. Never change scope or performance targets silently.

## 14. Benchmark execution and release evidence

### Decide what each comparison establishes

| Experiment | Control | Evidence |
| --- | --- | --- |
| Fragmentation and job completion | Default scheduler and upstream NodeResourcesFit MostAllocated. Use identical arrivals, GPU capacities, eligible nodes, and simulated runtimes. | Show whether Atlas preserves capacity for larger jobs and how that affects queue delay, completed jobs, and allocation utilization. |
| Contribution of topology and packing | Atlas Filter with upstream scoring, packing-only with the same filter, and full Atlas scoring. Keep topology observations and hard eligibility fixed across the policy variants. | Attribute differences to scoring choices. Report any end-to-end comparison that gives one scheduler additional topology information separately. |
| Scheduling cost | Build the baseline and Atlas against the same upstream version. Keep CPU budget, candidate settings, leader configuration, and workload fixed. | Report scheduling-attempt latency, successful binding throughput, CPU, RSS, and retries over the same measurement window. |
| Failure handling | Submit the same workload with and without a reproducible inventory staleness or node UID replacement event. | Publish the relevant scheduling events, a count of invalid placements, and time from valid inventory restoration to the first eligible bind. |
| Real hardware, if funded | Match GPU model, interconnect, software stack, workload, and runtime settings across runs. | Report NCCL bandwidth and training step time with hardware details. Record any missing measurements as pending or out of scope. |

### Make the primary metrics reproducible

- **Fragmentation**. Preregister a probe shape with a per-pod GPU count and hard eligibility constraints. At each sample, sum the free GPUs on eligible nodes with strictly fewer free GPUs than the probe request. Divide by all free GPUs on eligible nodes in the same snapshot. Record zero-free-capacity snapshots separately and freeze the aggregation rule before running experiments. Report absolute percentage-point and relative changes when the baseline denominator permits.
- **Job completion**. Measure submission to observed completion. In simulation, use the same harness-supplied job runtimes across scheduler variants and finish a multi-pod job when its final member completes. Publish completion counts at the fixed cutoff and the fraction of jobs still pending or running. Keep scheduling attempt latency, queue delay, and job completion time separate.
- **Correctness**. Record the relevant scheduling snapshot and inventory revision for each checked decision. Classify hard-constraint violations, unexpected binding outcomes, and post-bind kubelet admission failures separately. Include the total number of decisions checked and the fault scenarios exercised.
- **Reproduction**. Preserve the commit, image digests, node and workload manifests, seeds, raw per-run data, analysis commands, and the scheduler resource budget. Pair runs by seed and calculate uncertainty across runs. Keep failed runs visible with their failure reason.

### Assemble the MVP review package

| Reviewer question | Artifact |
| --- | --- |
| What did you build and why? | A one-page project overview, the architecture diagram, and ADRs covering framework integration, inventory trust, and the scoring trade-off. |
| What changed under a fair comparison? | A compact results table with baseline and Atlas values, units, paired effect estimates, uncertainty, and links to the raw artifacts. Include a regression or workload where the benefit disappears if one is observed. |
| Will this behave correctly when the cluster changes? | An actual framework integration test and a short stale-inventory demonstration with events and recovery. |
| Can someone else run it? | A tagged source snapshot, a verified cloud reproduction command, pinned dependencies, and deployment and rollback steps. |

Use the proposed gates in section 7 to assess the results. Every measurement is **pending** until a run produces evidence. If a gate is missed, publish the observed value and its limitations and record the decision before changing the threshold or scope.
