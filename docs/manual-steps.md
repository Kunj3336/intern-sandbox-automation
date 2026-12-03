# Week 1: Manual Team Sandbox Setup & Teardown Inventory

Before automating intern team sandboxes, every manual step required to onboard and offboard a single team (`TEAM=lab-team-03`) was documented in strict dependency order.

## 1. Provisioning Sequence (Manual Equivalent of `make team-up`)

1. **Isolated Team Network:** Create dedicated subnet/bridge network `sandbox-net-<TEAM>` labeled `managed_by=intern-sandbox`, `team=<TEAM>`.
2. **Team Sandbox VM / Compute Instance:** Launch Ubuntu 24.04 LTS instance `sandbox-vm-<TEAM>` attached to `sandbox-net-<TEAM>`.
3. **Nomad Namespace & Scoped ACL:** Create Nomad namespace `<TEAM>`, apply ACL policy `team-<TEAM>-policy` (`namespace "<TEAM>" { policy = "write" }`), and issue a scoped Nomad client token.
4. **VM Baseline Software:** Install baseline packages (`curl`, `jq`, `git`, `ca-certificates`, `unzip`) and write `/etc/sandbox-team.json`.
5. **WireGuard VPN Peer:** Generate Curve25519 keypair for `<TEAM>`, assign deterministic `/32` IP (`10.200.<octet1>.<octet2>/32`), and append `[Peer]` to `/etc/wireguard/wg0-lab.conf`.
6. **PostgreSQL Database & Role:** Create non-superuser login role `<team_slug>_user` and database `<team_slug>_db` owned by `<team_slug>_user`.
7. **S3-Compatible Object Storage Bucket:** Create bucket `sandbox-<TEAM>` tagged `team=<TEAM>`, `managed_by=intern-sandbox`.

## 2. Deprovisioning Sequence (Reverse Dependency Order — `make team-down`)

1. Remove team S3 bucket `sandbox-<TEAM>` (emptying objects first).
2. Drop PostgreSQL database `<team_slug>_db` and role `<team_slug>_user`.
3. Remove `<TEAM>` `[Peer]` block from `/etc/wireguard/wg0-lab.conf` and delete local key files.
4. Destroy Terraform-managed Nomad ACL token/policy, Nomad namespace `<TEAM>`, sandbox VM `sandbox-vm-<TEAM>`, and network `sandbox-net-<TEAM>`.
5. Run leftover verification across Docker, WireGuard, Nomad, PostgreSQL, and S3.
