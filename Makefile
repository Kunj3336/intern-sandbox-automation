SHELL := /bin/bash
TEAM ?=

.PHONY: help lab-up lab-bootstrap lab-down team-up team-down team-check soak

help:
	@echo "Targets: lab-up, lab-bootstrap, lab-down, team-up TEAM=<id>, team-down TEAM=<id>, team-check TEAM=<id>, soak"

lab-up:
	docker compose -f docker-compose.lab.yml up -d

lab-bootstrap:
	@./scripts/lab-bootstrap.sh

lab-down:
	docker compose -f docker-compose.lab.yml down

team-up:
	@./scripts/team-up.sh "$(TEAM)"

team-down:
	@./scripts/team-down.sh "$(TEAM)"

team-check:
	@./scripts/team-check.sh "$(TEAM)" --expect-present

soak:
	@./scripts/soak.sh
