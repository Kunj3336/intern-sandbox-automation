# Operator Runbook: Recovery & Manual Cleanup

Recovery procedures when `make team-up` or `make team-down` stops halfway.

## 1. Diagnose Partial Failure
```bash
./scripts/team-check.sh <TEAM> --expect-present
ls -la .lab-state/tf-<TEAM>/ .lab-state/teams/<TEAM>/
```

## 2. Recover Interrupted `team-up`
Re-running `make team-up TEAM=<TEAM>` safely resumes idempotent provisioning.
* **Stale Terraform lock:** Confirm no `terraform` process is running, delete `.lab-state/tf-<TEAM>/.terraform.tfstate.lock.info`, and re-run `make team-up TEAM=<TEAM>`.
* **Nomad `403 Permission denied`:** Run `make lab-bootstrap` and re-run `make team-up TEAM=<TEAM>`.

## 3. Manual Cleanup After Interrupted `team-down`
Clean up in reverse dependency order (`TEAM=<TEAM>`, `TEAM_SLUG=${TEAM//-/_}`):
1. **S3 bucket:** Empty and delete `sandbox-<TEAM>` on `http://127.0.0.1:4566`.
2. **PostgreSQL:** `DROP DATABASE IF EXISTS ${TEAM_SLUG}_db;` and `DROP ROLE IF EXISTS ${TEAM_SLUG}_user;`.
3. **WireGuard:** Remove `# BEGIN TEAM <TEAM>` through `# END TEAM <TEAM>` from `.lab-state/wg0-lab.conf`.
4. **Nomad:** Delete ACL token `team-<TEAM>-token`, policy `team-<TEAM>-policy`, and namespace `<TEAM>`.
5. **Docker & State:** Run `docker rm -f sandbox-vm-<TEAM>`, `docker network rm sandbox-net-<TEAM>`, and `rm -rf .lab-state/tf-<TEAM> .lab-state/teams/<TEAM>`.
6. **Verify:** Run `./scripts/team-check.sh <TEAM> --expect-absent`.
