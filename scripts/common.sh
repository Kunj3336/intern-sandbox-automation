#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_ROOT="${REPO_ROOT}/.lab-state"
export LAB_PG_PASSWORD="${LAB_PG_PASSWORD:-labadminpassword}"

validate_team() {
  local team="${1:-}"
  if [[ -z "$team" ]]; then
    echo "ERROR: TEAM is required (e.g., make team-up TEAM=lab-team-03)" >&2
    exit 2
  fi
  if [[ ! "$team" =~ ^[a-z0-9][a-z0-9-]{1,30}[a-z0-9]$ ]]; then
    echo "ERROR: Invalid TEAM '$team'. Must be 3-32 lowercase alphanumeric chars or hyphens." >&2
    exit 2
  fi
}

check_lab_endpoints() {
  docker info >/dev/null 2>&1 || { echo "ERROR: Docker daemon not reachable." >&2; exit 1; }
  curl -sf http://127.0.0.1:4646/v1/status/leader >/dev/null || { echo "ERROR: Lab Nomad (:4646) not reachable." >&2; exit 1; }
  pg_isready -h 127.0.0.1 -p 5432 -U labadmin >/dev/null 2>&1 || { echo "ERROR: Lab Postgres (:5432) not reachable." >&2; exit 1; }
  curl -sf http://127.0.0.1:4566/_localstack/health >/dev/null || { echo "ERROR: Lab LocalStack S3 (:4566) not reachable." >&2; exit 1; }
  if [[ ! -s "${STATE_ROOT}/nomad.token" ]]; then
    echo "ERROR: Missing ${STATE_ROOT}/nomad.token. Run 'make lab-bootstrap' first." >&2
    exit 1
  fi
}
