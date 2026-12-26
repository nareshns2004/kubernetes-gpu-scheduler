# Atlas scheduler command

The binary delegates command parsing, framework setup and binding to Kubernetes.
Always pass the chart's configuration to select the atlas profile and dedicated
Lease. Running without configuration can select the default scheduler profile.

Run `make deps build` in the cloud workspace. The scratch image uses the same
executable path as the upstream chart. `make smoke-wrapper` loads it into kind
and disables registry pulls so a missing local build fails visibly.
