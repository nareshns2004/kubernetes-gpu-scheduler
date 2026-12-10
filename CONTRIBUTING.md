# Contributing to Atlas

Start with the [engineering charter](docs/design.md) and [implementation plan](docs/implementation-plan.md). Follow [AGENTS.md](AGENTS.md) for phase boundaries and repository conventions.

For a proposed change, describe the user problem, the phase it belongs to, the behavior it changes, and how it will be verified. Update the affected architecture decision when a change alters a documented trade-off. Keep pure scheduling policy independent of Kubernetes adapters.

Run builds, dependency downloads, containers, and Kubernetes tests in the cloud workspace. The [Phase 0 plan](docs/implementation-plan.md#phase-0-deliverables) tracks the checks as they are implemented. In the pull request, record the exact commands and outcomes, including any skipped checks. Include the relevant integration case for changes to scheduler behavior or inventory handling.

For performance changes, link the matched baseline and Atlas runs, configuration and seeds, raw artifacts, and observed trade-offs. Report regressions and failed runs with the same detail as improvements.
