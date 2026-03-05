# sfdx-metadata-diff-pr

**Metadata “Diff PR” with Root‑Cause Attribution** for Salesforce orgs.

This app captures lightweight metadata snapshots at two points in time, shows a pull‑request‑style diff of what changed, and adds **“who/what likely caused it”** hints by correlating changes with **Setup Audit Trail** entries and detected deployment windows.

**Public credit:** Jyotishko Roy (ORCID: https://orcid.org/0009-0000-2837-4731)

---

## What it does

- **Snapshot** selected metadata families on demand or on a schedule.
- Compute **stable hashes** per component (schema + text artifacts).
- Produce a **PR‑style diff**:
  - Added / removed / modified “files”
  - Risk labels (LOW / MEDIUM / HIGH) per change type
  - Optional side‑by‑side line diff for text payloads (Apex/VF/JSON), when available
- **Root‑cause hints**
  - Setup Audit Trail correlation for the window between two snapshots
  - Deployment window grouping (heuristics over audit events)

---

## What’s included out of the box

This repository is a ready‑to‑deploy Salesforce DX project:

- Apex services + tests
- Lightning Web Components UI (SLDS‑styled)
- Settings panel (guided configuration)
- Permission set for admins
- Custom objects to store snapshot history (**only** what is necessary)

---

## Quick start (any org)

1. Install Salesforce CLI (`sf`)
2. Clone this repo
3. Authenticate to your target org
4. Deploy the project
5. Assign the permission set
6. Run the Setup Wizard

```bash
git clone https://github.com/<you>/sfdx-metadata-diff-pr.git
cd sfdx-metadata-diff-pr

sf org login web -r https://login.salesforce.com
sf project deploy start

sf org assign permset -n MDiff_Admin
```

Then open **App Launcher → “Metadata Diff PR” → open the app tab → “Settings”** and finish configuration.

> Full instructions: see **[SETUP.md](SETUP.md)**

---

## Permissions & governance

- Intended for **admins** and release engineers.
- Setup Audit Trail correlation requires users to have **View Setup and Configuration** (or equivalent).
- Snapshot storage is controlled by retention settings (default: 30 days).

The app stores:
- Snapshot metadata hashes and minimal component payloads required for diffs
- Correlation data (audit entries) is queried live; it is **not duplicated** into storage

See **[docs/privacy.md](docs/privacy.md)**.

---

## Repo layout

- `force-app/main/default/` — Salesforce metadata
- `scripts/` — helper scripts (snapshot, reschedule)
- `.github/` — issue templates + PR template + CI checks
- `docs/` — architecture notes

---

## License

Licensed under **Apache-2.0**. See **[LICENSE](LICENSE)** and **[NOTICE](NOTICE)**.

Citation metadata is provided in **[CITATION.cff](CITATION.cff)**.

---

## Support / contact

- Use GitHub Issues for bugs and enhancements.
- Security issues: see **[SECURITY.md](SECURITY.md)**.
