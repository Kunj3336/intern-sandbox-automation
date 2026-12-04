#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEAMS=("lab-team-01" "lab-team-02" "lab-team-03")

for t in "${TEAMS[@]}"; do
  echo ">>> [SOAK UP] Provisioning ${t}..."
  "${REPO_ROOT}/scripts/team-up.sh" "$t"
done

for t in "${TEAMS[@]}"; do
  "${REPO_ROOT}/scripts/team-check.sh" "$t" --expect-present
done

for t in "${TEAMS[@]}"; do
  echo ">>> [SOAK DOWN] Destroying ${t}..."
  "${REPO_ROOT}/scripts/team-down.sh" "$t"
done

for t in "${TEAMS[@]}"; do
  "${REPO_ROOT}/scripts/team-check.sh" "$t" --expect-absent
done

echo "SOAK TEST PASSED: All 3 teams created, verified, and destroyed with zero leftovers."
