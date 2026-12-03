# Intern Team Sandbox Automation

Automated, self-contained provisioning and teardown pipeline for isolated intern team sandboxes using **Terraform**, **Ansible**, **Docker**, **HashiCorp Nomad**, **WireGuard**, **PostgreSQL**, and **S3-compatible object storage (LocalStack)**.

Every team sandbox is provisioned with strict ownership metadata (`managed_by=intern-sandbox`, `team=<TEAM>`), per-team isolated Terraform state, fail-closed input validation, and automated zero-leftover teardown verification.

---

## Architecture & Lifecycle Flow

```text
make team-up TEAM=lab-team-03
  ├── [1] Input & Environment Guardrails (scripts/common.sh)
  │     ├── Validates TEAM against regex: ^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$
  │     └── Verifies local lab endpoints (Docker, Nomad :4646, Postgres :5432, S3 :4566)
  │
  ├── [2] Terraform Per-Team Isolated State (.lab-state/tf-<TEAM>/terraform.tfstate)
  │     ├── modules/network    -> Isolated Docker bridge network (`sandbox-net-<TEAM>`)
  │     ├── modules/vm         -> Ubuntu 24.04 sandbox container (`sandbox-vm-<TEAM>`)
  │     └── modules/nomad-team -> Nomad namespace (`<TEAM>`), scoped ACL policy & client token
  │
  ├── [3] Ansible Team Configuration (ansible/site.yml)
  │     ├── vm_baseline        -> Writes `/etc/sandbox-team.json` ownership metadata inside VM
  │     ├── wireguard_peer     -> Generates Curve25519 keypair & deterministic `/32` peer entry
  │     ├── postgres_team      -> Creates login role (`<team_slug>_user`) & DB (`<team_slug>_db`)
  │     └── s3_team_bucket     -> Creates & tags S3 bucket (`sandbox-<TEAM>`)
  │
  └── [4] Automated Verification (scripts/team-check.sh)
        └── Confirms all 8 team resources exist (`--expect-present`) or are absent (`--expect-absent`)
```

---

## Repository Structure

```text
intern-sandbox-automation/
├── Makefile                          # Single-command operator entrypoint (lab-up, team-up, team-down, team-check)
├── docker-compose.lab.yml            # Local backing lab services (PostgreSQL 16, LocalStack S3, Nomad 1.8.4)
├── docs/
│   ├── manual-steps.md               # Manual dependency inventory for provisioning & teardown
│   ├── design.md                     # Architecture, state isolation, and guardrail design
│   └── evidence/                     # Verification screenshots
│       ├── 02-terraform-plan.png
│       ├── 03-team-up-check.png
│       └── 04-team-down-clean.png
├── terraform/
│   ├── versions.tf                   # Terraform & provider constraints (kreuzwerker/docker ~> 3.6.0, nomad ~> 2.3.1)
│   ├── providers.tf                  # Local Docker socket & Nomad HTTP provider configuration
│   ├── variables.tf                  # Input validation rules for team_id and disposable-lab guard
│   ├── main.tf                       # Root module wiring network, vm, and nomad-team
│   ├── outputs.tf                    # Provisioned resource identifiers & private IP outputs
│   └── modules/
│       ├── network/main.tf           # Isolated per-team bridge network
│       ├── vm/main.tf                # Per-team Ubuntu 24.04 container attached to team network
│       └── nomad-team/main.tf        # Nomad namespace, namespace-scoped ACL policy, and client token
├── ansible/
│   ├── inventory/lab.ini             # Local execution inventory
│   ├── site.yml                      # Provisioning playbook
│   ├── teardown.yml                  # Reverse-dependency teardown playbook
│   └── roles/
│       ├── vm_baseline/tasks/        # Container metadata & baseline configuration
│       ├── wireguard_peer/tasks/     # Keypair generation, deterministic subnet IP, and peer cleanup
│       ├── postgres_team/tasks/      # Scoped PostgreSQL role & database lifecycle
│       └── s3_team_bucket/tasks/     # S3 bucket creation, tagging, emptying, and deletion
└── scripts/
    ├── common.sh                     # Fail-closed TEAM validation & lab health checks
    ├── team-up.sh                    # End-to-end team provisioning workflow
    ├── team-down.sh                  # Reverse-order teardown & zero-leftover audit
    └── team-check.sh                 # 8-point resource state verifier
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

# Wait for Nomad leader election and store local bootstrap management token
until curl -sf [http://127.0.0.1:4646/v1/status/leader](http://127.0.0.1:4646/v1/status/leader) | grep -q ":4647"; do sleep 1; done
mkdir -p .lab-state
curl -s -X POST [http://127.0.0.1:4646/v1/acl/bootstrap](http://127.0.0.1:4646/v1/acl/bootstrap) | jq -r '.SecretID' > .lab-state/nomad.token
chmod 600 .lab-state/nomad.token
```

### 2. Provision an Isolated Team Sandbox (`make team-up`)

```bash
make team-up TEAM=lab-team-03
```

### 3. Verify Sandbox State (`make team-check`)

```bash
make team-check TEAM=lab-team-03
```

### 4. Destroy Sandbox & Verify Zero Leftovers (`make team-down`)

```bash
make team-down TEAM=lab-team-03
```

### 5. Stop Shared Lab Services

```bash
make lab-down
```

---

## Guardrails & Safety Controls

| Control | Implementation | Purpose |
| :--- | :--- | :--- |
| **Fail-Closed Input Validation** | Regex `^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$` in `scripts/common.sh` & `terraform/variables.tf` | Rejects empty, malformed, or path-traversal `TEAM` values with exit code `2` |
| **Per-Team State Isolation** | `-state=.lab-state/tf-<TEAM>/terraform.tfstate` | Isolates state per team so destroying one sandbox never impacts other teams |
| **Environment Guard** | `lab_environment == "disposable-lab"` validation in `terraform/variables.tf` | Prevents accidental execution outside the local lab boundary |
| **Explicit Resource Ownership** | `managed_by=intern-sandbox` and `team=<TEAM>` labels/tags on networks, containers, and buckets | Enables deterministic auditing and cleanup |
| **Reverse-Order Teardown** | `ansible/teardown.yml` runs before `terraform destroy`, followed by `team-check.sh --expect-absent` | Empties S3 buckets, drops DBs/roles, removes WireGuard peers, and destroys compute/network cleanly |

---

## Verification Evidence

### 1. Terraform Dry-Run Plan (`lab-team-03`)
Validates creation of the isolated Docker network, Ubuntu container, Nomad namespace, scoped ACL policy, and client token (`6 to add, 0 to change, 0 to destroy`):

![Terraform Plan Output](docs/evidence/02-terraform-plan.png)

### 2. End-to-End Provisioning & 8-Point Health Check (`make team-up`)
Confirms Terraform provisioning, Ansible role execution (`vm_baseline`, `wireguard_peer`, `postgres_team`, `s3_team_bucket`), and all 8 `team-check.sh` assertions passing:

![Team Up Verification](docs/evidence/03-team-up-check.png)

### 3. Full Teardown & Zero-Leftover Verification (`make team-down`)
Confirms reverse-order Ansible removal, Terraform destruction of all 6 resources, and all 8 `team-check.sh --expect-absent` assertions passing:

![Team Down Clean Verification](docs/evidence/04-team-down-clean.png)