#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

TEAM="${1:-}"
MODE="${2:---expect-present}"
validate_team "$TEAM"
check_lab_endpoints

TEAM_SLUG="${TEAM//-/_}"
NOMAD_TOKEN="$(cat "${STATE_ROOT}/nomad.token")"
FAIL=0

check_item() {
  local label="$1"
  local exists="$2"
  if [[ "$MODE" == "--expect-present" ]]; then
    if [[ "$exists" == "yes" ]]; then
      echo "  [OK]   ${label}: present"
    else
      echo "  [FAIL] ${label}: MISSING"
      FAIL=1
    fi
  else
    if [[ "$exists" == "no" ]]; then
      echo "  [OK]   ${label}: absent"
    else
      echo "  [FAIL] ${label}: LEFTOVER DETECTED"
      FAIL=1
    fi
  fi
}

echo "Checking sandbox state for ${TEAM} (${MODE})..."

docker network inspect "sandbox-net-${TEAM}" >/dev/null 2>&1 && net_ex="yes" || net_ex="no"
check_item "Docker network sandbox-net-${TEAM}" "$net_ex"

docker inspect "sandbox-vm-${TEAM}" >/dev/null 2>&1 && vm_ex="yes" || vm_ex="no"
check_item "Docker VM container sandbox-vm-${TEAM}" "$vm_ex"

curl -sf -H "X-Nomad-Token: ${NOMAD_TOKEN}" "http://127.0.0.1:4646/v1/namespace/${TEAM}" >/dev/null 2>&1 && ns_ex="yes" || ns_ex="no"
check_item "Nomad namespace ${TEAM}" "$ns_ex"

curl -sf -H "X-Nomad-Token: ${NOMAD_TOKEN}" "http://127.0.0.1:4646/v1/acl/policy/team-${TEAM}-policy" >/dev/null 2>&1 && pol_ex="yes" || pol_ex="no"
check_item "Nomad ACL policy team-${TEAM}-policy" "$pol_ex"

curl -sf -H "X-Nomad-Token: ${NOMAD_TOKEN}" "http://127.0.0.1:4646/v1/acl/tokens" | grep -q "\"Name\":\"team-${TEAM}-token\"" && tok_ex="yes" || tok_ex="no"
check_item "Nomad ACL token team-${TEAM}-token" "$tok_ex"

grep -q "# BEGIN TEAM ${TEAM}" "${STATE_ROOT}/wg0-lab.conf" 2>/dev/null && wg_ex="yes" || wg_ex="no"
check_item "WireGuard peer ${TEAM}" "$wg_ex"

PGPASSWORD="${LAB_PG_PASSWORD}" psql -h 127.0.0.1 -p 5432 -U labadmin -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='${TEAM_SLUG}_db';" | grep -q 1 && db_ex="yes" || db_ex="no"
check_item "Postgres database ${TEAM_SLUG}_db" "$db_ex"

PGPASSWORD="${LAB_PG_PASSWORD}" psql -h 127.0.0.1 -p 5432 -U labadmin -d postgres -tAc "SELECT 1 FROM pg_roles WHERE rolname='${TEAM_SLUG}_user';" | grep -q 1 && role_ex="yes" || role_ex="no"
check_item "Postgres role ${TEAM_SLUG}_user" "$role_ex"

python3 -c '
import sys, boto3
from botocore.exceptions import ClientError
s3 = boto3.client("s3", endpoint_url="http://127.0.0.1:4566", region_name="us-east-1", aws_access_key_id="test", aws_secret_access_key="test")
try:
    s3.head_bucket(Bucket=sys.argv[1])
    sys.exit(0)
except ClientError:
    sys.exit(1)
' "sandbox-${TEAM}" && s3_ex="yes" || s3_ex="no"
check_item "S3 bucket sandbox-${TEAM}" "$s3_ex"

[[ -d "${STATE_ROOT}/teams/${TEAM}" ]] && dir_ex="yes" || dir_ex="no"
check_item "Local state dir .lab-state/teams/${TEAM}" "$dir_ex"

exit $FAIL
