# Setup

This guide deploys the app to **any Salesforce org** (Developer, Sandbox, Production) using Salesforce CLI.

---

## Prerequisites

- Salesforce CLI (`sf`)
- A user with permission to deploy metadata (typically **System Administrator**)

---

## Deploy

```bash
sf org login web -r https://login.salesforce.com
sf project deploy start
```

If your org uses a custom domain for login, use that URL instead.

---

## Assign permissions

```bash
sf org assign permset -n MDiff_Admin
```

This permission set grants access to the snapshot objects and the UI tab.

---

## Configure settings

1. In Salesforce, open **App Launcher**
2. Search for **Metadata Diff PR**
3. Open the app
4. Open the **Settings** tab
5. Choose:
   - snapshot schedule (daily recommended)
   - retention
   - what families to track (schema / apex / vf / flows)

The settings panel will:
- store configuration in a List Custom Setting (`MDiffSettings__c`)
- schedule the snapshot job (if enabled)
- optionally take the first snapshot

---

## Take an on‑demand snapshot

From the app UI, click **Take Snapshot**.

Or use Anonymous Apex:

```apex
MDiffSnapshotService.takeSnapshot('Manual snapshot', 'MANUAL');
```

---

## Validate

1. Take two snapshots a few minutes apart
2. Make a small change (e.g., add a custom field or edit an Apex class)
3. Take another snapshot
4. Compare the two snapshots in the app

---

## Uninstall / cleanup

1. Unschedule the job (Setup → Apex Classes → Scheduled Jobs), remove **MDiffSnapshotScheduler**
2. Delete snapshot records:
   - `MDiffSnapshot__c`
   - `MDiffSnapshotItem__c`
3. Remove the permission set and app from the org

---

## Troubleshooting

### “Setup Audit Trail not accessible”
You likely lack permissions. Assign a profile/permission set with:
- View Setup and Configuration

### Large orgs / storage
If your org has extensive metadata, adjust the configuration:
- reduce tracked families
- reduce payload retention
- increase the “max items per snapshot” cap

See `docs/architecture.md` for design details.
