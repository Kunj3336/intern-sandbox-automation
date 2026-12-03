SHELL := /bin/bash
TEAM ?=

.PHONY: help lab-up lab-down team-up team-down team-check

help:
	@echo "Targets:"
	@echo "  make lab-up                 Start shared local lab services (Nomad, Postgres, S3)"
	@echo "  make lab-down               Stop shared local lab services"
	@echo "  make team-up TEAM=<id>      Provision and configure an isolated team sandbox"
	@echo "  make team-down TEAM=<id>    Destroy an isolated team sandbox and verify cleanup"
	@echo "  make team-check TEAM=<id>   Verify all sandbox resources exist for <id>"

lab-up:
	docker compose -f docker-compose.lab.yml up -d

lab-down:
	docker compose -f docker-compose.lab.yml down

team-up:
	@./scripts/team-up.sh "$(TEAM)"

team-down:
	@./scripts/team-down.sh "$(TEAM)"

team-check:
	@./scripts/team-check.sh "$(TEAM)" --expect-present
