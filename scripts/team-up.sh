#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TEAM="${1:-}"
validate_team "$TEAM"
check_lab_endpoints

TF_STATE_DIR="${STATE_ROOT}/tf-${TEAM}"
mkdir -p "$TF_STATE_DIR"
NOMAD_TOKEN="$(cat "${STATE_ROOT}/nomad.token")"

echo "==> [1/3] Provisioning Terraform resources for ${TEAM}..."
terraform -chdir="${REPO_ROOT}/terraform" apply -auto-approve   -state="${TF_STATE_DIR}/terraform.tfstate"   -var="team_id=${TEAM}"   -var="nomad_token=${NOMAD_TOKEN}"

echo "==> [2/3] Configuring Ansible team resources for ${TEAM}..."
ANSIBLE_LOCAL_TEMP=/tmp/.ansible-tmp TEAM="${TEAM}" ansible-playbook   -i "${REPO_ROOT}/ansible/inventory/lab.ini"   "${REPO_ROOT}/ansible/site.yml"

echo "==> [3/3] Running post-provision verification for ${TEAM}..."
"${REPO_ROOT}/scripts/team-check.sh" "$TEAM"
