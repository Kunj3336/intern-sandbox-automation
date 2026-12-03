# Sandbox Architecture & Guardrail Design

> **Lab Boundary Notice:** This repository targets a self-contained disposable lab environment (`DESKTOP-DOR1O2P`). Never point Terraform providers, Ansible inventories, or credentials at production infrastructure.

## Lifecycle Architecture

- **Step 1 — Input & Environment Guardrails (`scripts/common.sh`):**
  - Validates `TEAM` regex (`^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$`).
  - Verifies shared lab endpoints (Docker, Nomad `:4646`, Postgres `:5432`, S3 `:4566`).
- **Step 2 — Terraform Per-Team Isolated State (`.lab-state/tf-<TEAM>/`):**
  - `network` module: Docker bridge network `sandbox-net-<TEAM>`.
  - `vm` module: Ubuntu 24.04 container `sandbox-vm-<TEAM>`.
  - `nomad-team` module: Nomad namespace `<TEAM>`, scoped ACL policy, and client token.
- **Step 3 — Ansible Team Configuration (`ansible/site.yml`):**
  - `vm_baseline` role: Baseline packages + `/etc/sandbox-team.json`.
  - `wireguard_peer` role: Curve25519 keypair + `[Peer]` entry in `wg0-lab.conf`.
  - `postgres_team` role: Role `<team_slug>_user` + DB `<team_slug>_db`.
  - `s3_team_bucket` role: S3 bucket `sandbox-<TEAM>`.

## Isolation & Safety Guardrails

- **Per-Team State Isolation:** Every team runs with `-state=.lab-state/tf-<TEAM>/terraform.tfstate` so `team-down` can never touch another team's resources or shared lab services.
- **Explicit Ownership Metadata:** Every resource embeds `<TEAM>` (or `<team_slug>`) and carries `managed_by=intern-sandbox` labels.
- **Fail-Closed Validation:** Missing or invalid `TEAM` values exit immediately with code `2`.
