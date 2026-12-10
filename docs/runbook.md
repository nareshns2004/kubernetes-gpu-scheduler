# Atlas operational runbook draft

The cloud implementation will fill in exact installation, diagnostic, and rollback commands after validating the named-scheduler smoke test.

1. Validate the active kubeconfig context and the selected Kubernetes and image versions.
2. Install the baseline chart, then check rollout, scheduler readiness, and Lease ownership.
3. For a pending pod, inspect `spec.schedulerName`, scheduling events, eligible nodes and resource availability, followed by scheduler logs and metrics.
4. When topology filtering is enabled, check topology status, observation age, and node UID.
5. For rollback, stop opt-in submissions, account for pending workloads, and recreate affected pods with the desired scheduler. Uninstall Atlas once its pending workload queue has been handled.
