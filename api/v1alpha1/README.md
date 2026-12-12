# Atlas API drafts

Use `atlas.io/v1alpha1`. Draft structural schemas in `config/crd` and document optional versus required fields and example instances before enabling controllers.

- `GPUNodeTopology` is cluster-scoped. Its spec identifies the node. Controller-written status includes node UID, observation time, conditions, GPU model/count, fabric domain, NUMA summary, link capability, source, and schema version. Status conveys observed capability. Scheduler capacity comes from the framework cache.
- `GPUWorkload` is namespaced and reserved for the gang phase. Its draft spec defines minimum members, queue, timeout, and the ownership contract. Draft status tracks conditions, observed generation, admitted members, and reason. Resolve membership and partial-bind cleanup before enabling this API.
- Workloads opt in with `schedulerName: atlas` and request whole GPUs through `nvidia.com/gpu`. The Phase 1 Filter will validate `atlas.io/gpu-model` and `atlas.io/fabric-domain`. The scoring phase will define and validate `atlas.io/prefer-fast-fabric`.

The [topology sample](../../config/samples/gpunodetopology.yaml) shows the spec fields for the draft CRD. Use the target node name for both fields in test fixtures. The controller owns the status fields.
