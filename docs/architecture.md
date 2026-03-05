# Architecture

## Core ideas

Snapshots are built from **deterministic component fingerprints**:

- Each component is represented as:
  - `type` (family)
  - `name` (API name)
  - `path` (PR-style display path)
  - `hash` (SHA-256 over canonical content)
  - optional `payload` (for richer diffs)

Two snapshots are compared by joining component keys (`type + name`) and comparing hashes.

## Storage model

- `MDiffSnapshot__c`
  - snapshot metadata (time, source, status, counts)
- `MDiffSnapshotItem__c`
  - per-component hash + optional payload

Snapshot payloads are *bounded* to protect org storage and governor limits. When payload is too large, the UI still shows hash-level changes and risk labels.

## Root-cause hints

The app correlates changes with activity between snapshot A and snapshot B:

- Setup Audit Trail events for the window are queried live.
- Heuristics group deployment-ish events into “deployment windows”.
- For each changed component, simple string matching attempts to map an audit entry to the component name.

This produces actionable, but intentionally conservative, “likely caused by” hints.

## Limits & performance

- Scanners are capped by configurable limits (max components per family).
- Work is split across small, testable units.
- UI loads summaries first; detailed payload is fetched on demand.
