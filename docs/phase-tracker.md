# Atlas phase tracker

Use this worksheet to record decisions, inputs, and evidence as each phase is approved. All exit evidence below is pending. See the [implementation plan](implementation-plan.md) and [design gates](design.md#9-delivery-plan-and-gates).

| Phase | Inputs to fill in | Exit evidence to attach |
| --- | --- | --- |
| 0 · Upstream baseline | Kubernetes patch, Go version, staging module pins, kind and Helm versions, image digests, cloud workspace. | Cloud command results for `make lint test race build generate`, Helm lint, and `make kind-up smoke kind-down`. Include both scheduler binding events. |
| 1 · Inventory and Filter | Discovery source, trust model, mixed-model reporting, freshness configuration, mocked GPU resources. | Reconciliation and framework tests, preserved upstream feasibility, and a successful mocked GPU bind with an upstream comparison. |
| 2 · Scoring and replay | Score weights, model classes, probe shape, trace seeds, baseline profiles, scheduler CPU budget. | Score and race tests, replay results, and paired fragmentation and latency measurements. |
| 3 · Gang admission | Membership and owner contract, group size, timeout, retry and partial-bind cleanup policy. | Timeout, cancellation, failed bind and restart results with reservation cleanup verified. |
| 4 · Fairness and scale | Quota units, aging rules, feasible-load wait target, simulator versions, offered loads and metric labels. | Tenant GPU-seconds, queue delay, throughput, scale and fault results, with raw artifacts. |
| 5 · Release | Release version, image digests, test environments, hardware budget and availability. | Install and rollback checks, security review, reproducible report and demo. Include hardware findings when measured. |

## Record for each phase

- Approval and scope — Pending
- Decision links and input values — Pending
- Commit, environment and pinned tool versions — Pending
- Exact commands and exit statuses — Pending
- Logs, raw data and report links — Pending
- Open issues and gate decision — Pending

## Phase 0 implementation record

The wrapper targets Kubernetes v1.35.0 to match the existing kind node and
upstream chart. Its upstream go.mod declares Go 1.25.0. Atlas replaces the
upstream local staging references with v0.35.0 modules. These are candidate
pins pending cloud resolution. The workflow retains the resolved module pair
for review. Commit the reviewed files and enforce a clean module diff before
closing this gate. Image digest verification, license and vulnerability review,
and cloud bind evidence remain open.

Offline checks passed with exit 0 for `make generate`, `python3 hack/check-contract.py`,
`gofmt -l api cmd internal`, both integration scripts under `bash -n`, and
`git diff --check`. The local toolchain is Go 1.18.1 and Helm is absent.
No cloud jobs were dispatched. The next gated phase covers trusted discovery,
cache freshness, node UID replacement and a mocked GPU bind.
