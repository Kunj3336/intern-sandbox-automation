# Intern Team Sandbox Automation

Automated, self-contained provisioning and teardown pipeline for isolated intern team sandboxes using **Terraform**, **Ansible**, **Docker**, **HashiCorp Nomad (v2.1.1)**, **WireGuard**, **PostgreSQL**, and **S3-compatible object storage (LocalStack)**.

Every team sandbox is provisioned with strict ownership metadata (`managed_by=intern-sandbox`, `team=<TEAM>`), per-team isolated Terraform state, fail-closed input validation, collision-safe WireGuard IP allocation, and automated 10-point zero-leftover verification.

---

## Architecture & Lifecycle Flow

```text
make team-up TEAM=lab-team-03
  ├── [1] Input & Environment Guardrails (scripts/common.sh)
  │     ├── Validates TEAM against regex: ^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$
  │     └── Verifies local lab endpoints (Docker, Nomad :4646, Postgres :5432, S3 :4566)
  │
  ├── [2] Terraform Per-Team Isolated State (.lab-state/tf-<TEAM>/terraform.tfstate)
  │     ├── modules/network    -> Isolated Docker bridge network (sandbox-net-<TEAM>)
  │     ├── modules/vm         -> Ubuntu 24.04 sandbox container (sandbox-vm-<TEAM>)
  │     └── modules/nomad-team -> Nomad namespace (<TEAM>), scoped ACL policy & client token
  │
  ├── [3] Ansible Team Configuration (ansible/site.yml)
  │     ├── vm_baseline        -> Writes /etc/sandbox-team.json ownership metadata inside VM
  │     ├── wireguard_peer     -> Generates Curve25519 keypair & collision-free /32 peer entry
  │     ├── postgres_team      -> Creates login role (<team_slug>_user) & DB (<team_slug>_db)
  │     └── s3_team_bucket     -> Creates & tags S3 bucket (sandbox-<TEAM>)
  │
  └── [4] Automated 10-Point Verification (scripts/team-check.sh)
        └── Confirms all 10 team resources exist (--expect-present) or are absent (--expect-absent)
```

---

## Repository Structure

```text
intern-sandbox-automation/
├── Makefile                          # Single-command operator entrypoint (lab-up, lab-bootstrap, team-up, team-down, soak)
├── docker-compose.lab.yml            # Local backing lab services (PostgreSQL 16, LocalStack S3, Nomad 2.1.1)
├── docs/
│   ├── design.md                     # Architecture, state isolation, and guardrail design
│   ├── manual-steps.md               # Manual dependency inventory for provisioning & teardown
│   ├── RUNBOOK.md                    # Operator recovery & manual cleanup procedures
│   └── evidence/                     # Verification screenshots
│       ├── 02-terraform-plan.png
│       ├── 03-team-up-check.png
│       ├── 04-team-down-clean.png
│       ├── 05-soak-three-teams.png
│       └── 06-break-and-fix.png
├── terraform/
│   ├── .terraform.lock.hcl           # Pinned provider versions (kreuzwerker/docker, hashicorp/nomad)
│   ├── versions.tf                   # Terraform & provider version constraints
│   ├── providers.tf                  # Local Docker socket & Nomad HTTP provider configuration
│   ├── variables.tf                  # Input validation rules for team_id and disposable-lab guard
│   ├── main.tf                       # Root module wiring network, vm, and nomad-team
│   ├── outputs.tf                    # Provisioned resource identifiers & private IP outputs
│   └── modules/
│       ├── network/main.tf           # Isolated per-team bridge network
│       ├── vm/main.tf                # Per-team Ubuntu 24.04 container attached to team network
│       └── nomad-team/main.tf        # Nomad namespace, namespace-scoped ACL policy, and client token
├── ansible/
│   ├── group_vars/all.yml            # Centralized lab credentials & endpoint settings
│   ├── inventory/lab.ini             # Local execution inventory
│   ├── site.yml                      # Idempotent provisioning playbook
│   ├── teardown.yml                  # Reverse-dependency teardown playbook
│   └── roles/
│       ├── vm_baseline/tasks/        # Container metadata & baseline configuration
│       ├── wireguard_peer/tasks/     # Keypair generation, collision-free subnet IP, and peer cleanup
│       ├── postgres_team/tasks/      # Scoped PostgreSQL role & database lifecycle
│       └── s3_team_bucket/tasks/     # S3 bucket creation, tagging, emptying, and deletion
└── scripts/
    ├── common.sh                     # Fail-closed TEAM validation & lab health checks
    ├── lab-bootstrap.sh              # Idempotent Nomad ACL leader wait & bootstrap token setup
    ├── team-up.sh                    # End-to-end team provisioning workflow
    ├── team-down.sh                  # Reverse-order teardown & zero-leftover audit
    ├── team-check.sh                 # 10-point resource state verifier
    └── soak.sh                       # Sequential 3-team create/verify/destroy soak test
```

---

## Prerequisites

* **OS / Runtime:** Ubuntu (WSL2 or Linux) with Docker Engine (`API >= 1.44`) and Docker Compose v2
* **CLI Tools:** `terraform` (`>= 1.6.0`), `ansible-playbook`, `wireguard-tools` (`wg`), `postgresql-client` (`psql`, `pg_isready`), `jq`, `curl`, `make`
* **Python Libraries:** `python3-psycopg2`, `boto3`

---

## Quick Start & Usage

### 1. Start Shared Local Lab Services & Bootstrap Nomad ACLs

```bash
make lab-up
make lab-bootstrap
```

### 2. Provision an Isolated Team Sandbox

```bash
make team-up TEAM=lab-team-03
```

### 3. Verify All 10 Sandbox Resources

```bash
make team-check TEAM=lab-team-03
```

### 4. Destroy Sandbox & Verify Zero Leftovers

```bash
make team-down TEAM=lab-team-03
```

### 5. Run the 3-Team Sequential Soak Test (`lab-team-01` .. `lab-team-03`)

```bash
make soak
```

### 6. Stop Shared Lab Services

```bash
make lab-down
```

---

## Guardrails & Emergency Runbook

| Control | Implementation | Purpose |
| :--- | :--- | :--- |
| **Fail-Closed Input Validation** | Regex `^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$` in `scripts/common.sh` & `terraform/variables.tf` | Rejects empty, malformed, or path-traversal `TEAM` values with exit code `2` |
| **Per-Team State Isolation** | `-state=.lab-state/tf-<TEAM>/terraform.tfstate` | Isolates state per team so destroying one sandbox never impacts other teams |
| **WireGuard IP Collision Guard** | Subnet probe loop in `ansible/roles/wireguard_peer/tasks/main.yml` | Checks `.lab-state/wg0-lab.conf` before assigning `/32` tunnel IPs so teams never collide |
| **10-Point Zero-Leftover Audit** | `scripts/team-check.sh --expect-absent` | Verifies Docker network/container, Nomad namespace/policy/token, WireGuard peer, Postgres DB/role, S3 bucket, and local state folder are removed |
| **Operator Recovery Runbook** | `docs/RUNBOOK.md` | Step-by-step recovery and manual reverse-order cleanup if `team-up` or `team-down` fails halfway |

---

## Verification Evidence

### 1. Terraform Dry-Run Plan (`lab-team-03`)
Validates creation of the isolated Docker network, Ubuntu container, Nomad namespace, scoped ACL policy, and client token (`6 to add, 0 to change, 0 to destroy`):

![Terraform Plan Output](docs/evidence/02-terraform-plan.png)

### 2. End-to-End Provisioning & Health Check (`make team-up`)
Confirms Terraform provisioning, Ansible role execution (`vm_baseline`, `wireguard_peer`, `postgres_team`, `s3_team_bucket`), and `team-check.sh` assertions passing:

![Team Up Verification](docs/evidence/03-team-up-check.png)

### 3. Full Teardown & Zero-Leftover Verification (`make team-down`)
Confirms reverse-order Ansible removal, Terraform destruction of all 6 resources, and `team-check.sh --expect-absent` assertions passing:

![Team Down Clean Verification](docs/evidence/04-team-down-clean.png)

### 4. Multi-Team Sequential Soak Test (`make soak`)
Creates, verifies, and destroys `lab-team-01`, `lab-team-02`, and `lab-team-03` one after another with all 10 `--expect-absent` checks passing per team:

![Soak Test Three Teams](docs/evidence/05-soak-three-teams.png)

### 5. Break-and-Fix Self-Healing Demo (`lab-team-01`)
After manually deleting `sandbox-lab-team-01` S3 bucket (`team-check.sh` fails on missing bucket), re-running `make team-up TEAM=lab-team-01` detects the drift (`changed=1` on `s3_team_bucket`, `ok=8` on unchanged resources) and restores all 10 checks to `[OK]`:

![Break and Fix Recovery](docs/evidence/06-break-and-fix.png)