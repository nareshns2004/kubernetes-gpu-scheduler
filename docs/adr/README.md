# Architecture decision drafts

| Topic | Design direction | Open decision |
| --- | --- | --- |
| Scheduler framework | Wrap the upstream command and use a named profile. Preserve default filters and binding behavior. | Verify and pin the cloud compatibility matrix and Lease RBAC. |
| Inventory | Publish trusted node-wide capabilities via cluster-scoped topology status. Keep device allocation with the kubelet and device plugin. | Choose the discovery source, mixed-model reporting contract, and status writer RBAC. |
| Scoring | Start with the weighted packing, topology, and scarcity proposal in the design. | Approve traces, weights and comparison baselines before collecting results. |
| Gang semantics | Bound Reserve/Permit waiting and reconcile partial binds. | Define workload ownership validation and the owner-approved retry and cleanup contract before Phase 3. |
