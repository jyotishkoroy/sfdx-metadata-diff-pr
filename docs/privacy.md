# Privacy & data handling

This app is designed to be lightweight and admin-only.

## Data stored
- Snapshot timestamps, status, and summary metrics
- Component hashes for tracked families
- Optional bounded payloads required to render diffs

## Data not stored
- Setup Audit Trail entries are queried live for the comparison window and are not persisted.

## Retention
Retention is configurable. Default is 30 days.

## Access
Access is restricted via the `MDiff_Admin` permission set (plus object CRUD/FLS).
