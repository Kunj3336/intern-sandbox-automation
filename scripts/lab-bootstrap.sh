#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STATE_ROOT="${REPO_ROOT}/.lab-state"
mkdir -p "$STATE_ROOT"

echo "Waiting for Nomad leader election..."
until curl -sf http://127.0.0.1:4646/v1/status/leader | grep -q ":4647"; do
  sleep 1
done

if [[ -s "${STATE_ROOT}/nomad.token" ]] && curl -sf -H "X-Nomad-Token: $(cat "${STATE_ROOT}/nomad.token")" http://127.0.0.1:4646/v1/acl/tokens >/dev/null 2>&1; then
  echo "Nomad ACL token already valid at .lab-state/nomad.token"
  exit 0
fi

curl -sf -X POST http://127.0.0.1:4646/v1/acl/bootstrap | jq -r '.SecretID' > "${STATE_ROOT}/nomad.token"
chmod 600 "${STATE_ROOT}/nomad.token"
echo "Nomad bootstrapped cleanly (.lab-state/nomad.token saved)."
