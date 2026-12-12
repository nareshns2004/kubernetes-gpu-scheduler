# Topology inventory

Phase 1 owns discovery adapters, node lifecycle reconciliation, and the informer-backed topology reader. Store capability observations with their source, timestamp, verification status, and node UID. Keep scheduler reads local to the cache and bound startup sync. Cover conflict handling, staleness, deletion, and same-name node replacement.

Fill in the discovery source, administrator trust assumptions, status ownership, and freshness configuration in the inventory ADR.
