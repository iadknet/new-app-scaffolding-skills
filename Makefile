.DEFAULT_GOAL := help

AQUA_ROOT_DIR ?= $(CURDIR)/.tools/aqua
export AQUA_ROOT_DIR
export AQUA_ENFORCE_CHECKSUM := true
export AQUA_ENFORCE_REQUIRE_CHECKSUM := true
export PATH := $(AQUA_ROOT_DIR)/bin:$(PATH)

.PHONY: help setup require-bats project-precommit quality skill-check skill-check-llm toolchain-audit update-python-tools check test test-docker-integration test-sandbox-simulation

BATS := $(AQUA_ROOT_DIR)/bin/bats

help: ## Show development targets.
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-27s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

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

toolchain-audit: ## Validate and scan the dependencies of the pinned tools, the skill scanner and Copier.
	@scripts/toolchain-audit

update-python-tools: ## Refresh both uv.lock files with releases at least seven days old.
	@for project in template/kits/project/skill-scanner tools/copier; do \
		UV_PYTHON_INSTALL_DIR="$(CURDIR)/.tools/uv-python" uv lock --upgrade --managed-python --project "$$project" || exit 1; \
	done
	@printf 'Review the uv.lock diffs, then run make setup and make check.\n'

check: quality test skill-check toolchain-audit ## Run every check: quality, tests, the skill scanner and the toolchain audit.

test: require-bats ## Render both stacks, run each one's make check, and run the unit tests.
	@$(BATS) tests/rendered-projects.bats tests/template.bats tests/dependency-audit.bats tests/toolchain-audit.bats tests/toolchain-inventory.bats tests/image-inventory.bats tests/python-tools.bats tests/skill-check.bats tests/skill-contracts.bats tests/docker-bootstrap.bats

test-docker-integration: require-bats ## Opt in with RUN_DOCKER_BOOTSTRAP_INTEGRATION=1 to exercise Docker and Trivy.
	@$(BATS) tests/docker-bootstrap-integration.bats

test-sandbox-simulation: require-bats ## Opt in with RUN_SANDBOX_SIMULATION=1 to build the kit images and replay the sandbox flow in Docker.
	@$(BATS) tests/sandbox-simulation.bats
