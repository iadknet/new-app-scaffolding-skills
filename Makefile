.DEFAULT_GOAL := help

AQUA_ROOT_DIR ?= $(CURDIR)/.tools/aqua
export AQUA_ROOT_DIR
export AQUA_ENFORCE_CHECKSUM := true
export AQUA_ENFORCE_REQUIRE_CHECKSUM := true
export PATH := $(AQUA_ROOT_DIR)/bin:$(PATH)

.PHONY: help setup require-bats project-precommit quality skill-check skill-check-llm check test test-docker-integration test-sandbox-simulation changelog release-check

BATS := $(AQUA_ROOT_DIR)/bin/bats

help: ## Show development targets.
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-24s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Install the pinned tools and the Git pre-commit hook.
	@template/scripts/install-hook
	@aqua install
	@scripts/install-python-tools
	@printf 'Setup complete.\n'

require-bats:
	@test -x "$(BATS)" || { printf '%s\n' 'Bats-core is not installed; run make setup.' >&2; exit 1; }

project-precommit: ## Run the checks of the Git pre-commit hook.
	@scripts/project-precommit

quality: require-bats ## Run ShellCheck and actionlint over this repository and the template.
	@$(BATS) tests/quality.bats

skill-check: ## Scan all repository skills for high-severity security findings.
	@scripts/skill-check

skill-check-llm: ## Scan repository skills with a configured LLM on demand.
	@scripts/skill-check --use-llm

check: quality test skill-check ## Run every check: quality, tests and the skill scanner.

test: require-bats ## Render all four answer sets, run each one's make check, and run the unit tests.
	@$(BATS) tests/rendered-projects.bats tests/template.bats tests/prd-tools.bats tests/policy-check.bats tests/dependency-policy.bats tests/dependency-audit.bats tests/changelog.bats tests/skill-check.bats tests/skill-contracts.bats tests/docker-bootstrap.bats

test-docker-integration: require-bats ## Opt in with RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 to exercise Docker and Trivy.
	@$(BATS) tests/docker-bootstrap-integration.bats

test-sandbox-simulation: require-bats ## Opt in with RUN_SANDBOX_SIMULATION=1 to build the kit images and replay the sandbox flow in Docker.
	@$(BATS) tests/sandbox-simulation.bats

changelog: ## Generate a release section. Set VERSION=v<major>.<minor>.<patch>.
	@scripts/changelog "$(VERSION)"

release-check: ## Run all release checks. Set VERSION=v<major>.<minor>.<patch>.
	@scripts/release-check "$(VERSION)"
