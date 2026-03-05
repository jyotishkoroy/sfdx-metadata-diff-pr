# Risk model

Risk labels are intentionally simple and conservative:

- **HIGH**
  - Apex Triggers
  - Object/field deletes
  - Security-adjacent changes (permission sets/profiles) when enabled
- **MEDIUM**
  - Apex Classes
  - Custom Object schema changes
  - Flow activation/deactivation signals
- **LOW**
  - Visualforce markup edits
  - Static assets / labels (when enabled)

You can tune labels in `MDiffRisk` (Apex) for your environment.
