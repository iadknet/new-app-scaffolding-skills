.DEFAULT_GOAL := help

# The pinned tools live in .tools: a folder on the host and in CI, and in a
# sandbox a link to the kit image's /opt/project-tools.
export AQUA_CONFIG := $(CURDIR)/kits/project/aqua.yaml
export AQUA_ROOT_DIR := $(CURDIR)/.tools/aqua
export AQUA_ENFORCE_CHECKSUM := true
export AQUA_ENFORCE_REQUIRE_CHECKSUM := true
export PATH := $(AQUA_ROOT_DIR)/bin:$(PATH)

# The sandbox. AGENT_KIT is Docker's agent kit, pinned by digest and bumped by
# hand (see the README). SANDBOX is the sandbox's name.
SANDBOX ?= $(notdir $(CURDIR))
AGENT_KIT ?= docker.io/sbx/claude@sha256:ebe5a8def04afd68f9bf018017ac79a74ada4f683508b75e1547182724ccfef0
KITS := --kit ./kits/project $(if $(wildcard kits/workflow),--kit ./kits/workflow)
# For sandbox-review: the agent's branch, and the branch it is compared with.
BRANCH ?=
BASE ?= main
# A branch name comes from the agent, so neither Make nor the shell may parse
# it. Make would expand a value given on its command line, $(shell ...)
# included: take such values literally. The recipes then read them from the
# environment and quote them.
ifeq ($(origin SANDBOX),command line)
override SANDBOX := $(value SANDBOX)
endif
override AGENT_KIT := $(value AGENT_KIT)
override BRANCH := $(value BRANCH)
override BASE := $(value BASE)
export SANDBOX AGENT_KIT BRANCH BASE

.PHONY: help setup check project-precommit audit update-checksums sandbox sandbox-fetch sandbox-review

help: ## Show the project commands.
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z0-9_-]+:.*## / {printf "  %-18s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

setup: ## Install every pinned tool into .tools and install the Git pre-commit hook.
	@scripts/install-hook
	@kits/project/install-tools .tools
	@printf 'Setup complete.\n'

check: ## Run every check: policy, quality, skills, dependencies and the stack's own.
	@scripts/policy-check
	@scripts/quality-check
	@scripts/skill-check
	@scripts/dependency-audit
	@[ ! -x scripts/go-check ] || scripts/go-check

project-precommit: ## Run the checks of the Git pre-commit hook on the staged changes.
	@scripts/project-precommit

audit: ## Scan the whole Git history for secrets.
	@scripts/secret-scan history

update-checksums: ## Rewrite kits/project/aqua-checksums.json after a pin in aqua.yaml changed.
	@aqua update-checksum --prune

sandbox: ## Create this project's sandbox: the pinned agent on its own clone, with the kits.
	sbx create --name "$$SANDBOX" --clone --skills off $(KITS) "$$AGENT_KIT" .
	@printf 'Created. Start the agent with: sbx run %s\n' "$$SANDBOX"

sandbox-fetch: ## Fetch the agent's branches from the sandbox and list them. Checks nothing out.
	sbx exec "$$SANDBOX" true
	git fetch "sandbox-$$SANDBOX"
	@git for-each-ref --format='%(refname:lstrip=3)  %(objectname:short)  %(subject)' "refs/sandboxes/$$SANDBOX"

sandbox-review: ## Show a fetched branch's commits, signatures and diff. Set BRANCH=<name>.
	@[ -n "$$BRANCH" ] || { printf 'usage: make sandbox-review BRANCH=<name>\n' >&2; exit 2; }
	@git check-ref-format "refs/sandboxes/$$SANDBOX/$$BRANCH" || { printf 'sandbox-review: not a valid branch name: %s\n' "$$BRANCH" >&2; exit 2; }
	git log --show-signature "$$BASE..refs/sandboxes/$$SANDBOX/$$BRANCH"
	git diff --stat "$$BASE...refs/sandboxes/$$SANDBOX/$$BRANCH"
	git diff "$$BASE...refs/sandboxes/$$SANDBOX/$$BRANCH"
