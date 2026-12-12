# Integration coverage

| Phase | Scenario |
| --- | --- |
| 0 | `named-scheduler.sh` checks Atlas and default-scheduler binding in kind. |
| 1 | Drive the real Filter with fresh, stale, unknown and replaced inventory. Verify upstream feasibility filters and bind a pod requesting mocked GPUs. |
| 2 | Compare live scoring with replay fixtures and exercise upstream baseline profiles. |
| 3 | Exercise timeout, cancellation, bind failure, partial bind recovery and leader restart. |

Use an isolated cluster and retain scheduling events and scheduler logs on failure.
