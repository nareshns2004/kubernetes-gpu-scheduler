# Scheduling Framework adapters

Phase 1 owns PreFilter constraint parsing, immutable CycleState, and Filter checks against the synced inventory snapshot. Phase 2 adds PreScore and Score adapters backed by pure policy. Read allocatable and requested GPU capacity from framework NodeInfo, including assumed pods. Phase 3 wires Reserve and Permit for opted-in workloads.

Test the adapters through the real framework in `test/integration`. Keep Kubernetes API calls out of scheduling hooks.
