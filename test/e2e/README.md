# End-to-end scenarios

| Phase | Scenario | Inputs to supply |
| --- | --- | --- |
| 1 | Bind a GPU pod, invalidate inventory, and observe recovery after a fresh update. | Mock device plugin, topology observations, eligible and ineligible workload manifests. |
| 2 | Run equivalent mixed GPU workloads across scoring profiles. | Workload trace, node shapes, seeds and comparison configuration. |
| 3 | Recover from gang member cancellation and a leader restart. | Workload ownership, timeout budget, and failure injection steps. |
| 4 | Compare tenant admission under steady, bursty and infeasible demand. | Quotas, offered load, run duration and metrics queries. |
| 5 | Verify install, upgrade and rollback. Run the hardware scenario if funded. | Image digests, cluster versions and optional GPU environment. |

Record the command, expected outcome, actual outcome, and artifact location for each scenario.
