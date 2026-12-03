#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TEAM="${1:-}"
validate_team "$TEAM"
check_lab_endpoints

TF_STATE_DIR="${STATE_ROOT}/tf-${TEAM}"
NOMAD_TOKEN="$(cat "${STATE_ROOT}/nomad.token")"

echo "==> [1/3] Removing Ansible-managed resources for ${TEAM}..."
ANSIBLE_LOCAL_TEMP=/tmp/.ansible-tmp TEAM="${TEAM}" ansible-playbook   -i "${REPO_ROOT}/ansible/inventory/lab.ini"   "${REPO_ROOT}/ansible/teardown.yml"

echo "==> [2/3] Destroying Terraform-managed resources for ${TEAM}..."
if [[ -f "${TF_STATE_DIR}/terraform.tfstate" ]]; then
  terraform -chdir="${REPO_ROOT}/terraform" destroy -auto-approve     -state="${TF_STATE_DIR}/terraform.tfstate"     -var="team_id=${TEAM}"     -var="nomad_token=${NOMAD_TOKEN}"
  rm -rf "$TF_STATE_DIR"
fi

echo "==> [3/3] Verifying zero leftover resources for ${TEAM}..."
"${REPO_ROOT}/scripts/team-check.sh" "$TEAM" --expect-absent
