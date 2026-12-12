# Benchmark harness

Phase 2 begins deterministic replay and fragmentation comparisons. Reserve this layout for runnable benchmark inputs and code.

| Path | Contents to supply |
| --- | --- |
| `fixtures/` | Node shapes, synthetic topology, workload traces, seeds and expected fixture outcomes. |
| `replay/` | Deterministic replay driver and upstream, MostAllocated and Atlas configurations. |
| `analysis/` | Metric aggregation, paired comparisons, and plots. |
| `scale/` | Phase 4 simulator or KWOK configuration and failure injection. |

Freeze probe shapes, baselines, seeds, cutoff, and aggregation before comparative runs. Record measurements in [benchmark records](../docs/benchmarks/README.md). The `make bench` target reports that the harness is unimplemented until it is ready.
