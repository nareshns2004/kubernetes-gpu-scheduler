# Atlas repository guidance

Read [the design](docs/design.md) and [the implementation plan](docs/implementation-plan.md) before changing the project.

- The current authorization covers the directory scaffold and implementation plan. Run builds, dependency downloads, containers, and Kubernetes workloads in a cloud workspace when authorized.
- Phase 0 establishes the upstream scheduler baseline. Wait for explicit approval before starting Phase 1 or any subsequent phase. Follow the phase sequence in design section 9.
- Keep dependencies flowing from commands through Kubernetes adapters to pure policy. Policy must not import Kubernetes or controller packages. Use explicit interfaces and keep mutable state scoped to the owning component.
- Preserve upstream feasibility filters and default-scheduler behavior. Preserve kubelet and device plugin ownership of device assignment. Use the framework cache for capacity, including assumed pods. Never subtract reservations twice.
- For hard topology requirements, reject stale, unverified, unknown, or wrong-node-UID inventory. Treat unavailable optional topology neutrally. Keep API calls off the scheduling hot path.
- Keep incomplete plugins out of runnable profiles. Defer gang, fairness, and performance claims to their documented gates. Use measured results only.
- Phase 0 must implement and verify `make lint test race build generate`, Helm lint, and `make kind-up smoke kind-down` in the cloud. Keep `make bench` explicitly unimplemented until the benchmark harness exists.
- The current Git checkout has existing deletions from an unrelated project. Preserve that state and use an Atlas repository or branch explicitly prepared for Atlas before adding CI or publishing any changes.
