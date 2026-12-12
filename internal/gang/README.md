# Gang coordination

Phase 3 owns bounded waiting, pod-UID reservation state, idempotent cleanup, and workload reconciliation. Define the GPUWorkload owner contract and partial-bind recovery before introducing the API. Cover the Permit registration race, timeout, deletion, failed binds, and restart. Keep framework callbacks and API calls outside coordinator locks.
