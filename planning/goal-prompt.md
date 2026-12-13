The redesign in planning/scaffolding-reimagine-handoff.md is implemented on this branch. Read its "Current design" and "Decided by the owner" sections first; they win over every later section, which is evidence and history. The proof sections hold the kit files that actually ran, and "Setup proof" shows how tools install in a sandbox. planning/scaffolding-boundaries.html shows where each part lives.

The goal is met when all of this holds and you have printed each check's output in the conversation:

1. This repository is one Copier template with no tasks, migrations or Jinja extensions. `copier copy` renders a project without `--trust` for all four answer sets: stack none or go, workflow kit yes or no.
2. Each rendered project has a Makefile (setup, check, sandbox, two fetch-and-review targets), kits/project (tool image, install hook, commit signing), kits/workflow only when chosen, a plain Git pre-commit hook that calls make project-precommit with the skill scanner as one line of scripts/project-precommit, CI, Dependabot, SECURITY.md, a main ruleset file, AGENTS.md, and a README that covers host setup, the signing-key step, the ruleset import, fetch and review, and the pins bumped by hand.
3. In a project rendered from each answer set, after git init, `make setup` and `make check` exit 0, a normal commit passes the hook, and a commit that stages a skill the scanner rates high is refused.
4. Gone from the template and this repository: both shell initializers, the pre-commit framework, the npx skills step, and workflow or PRD files outside kits/workflow. There is no push kit, no stack kit and no network deny.
5. This repository's tests and CI render all four answer sets and run each one's make check; tests for removed parts are deleted; this repository's own `make check` exits 0.

Defaults where the design is open: one pin list, aqua.yaml in kits/project, read by the image build, make setup and CI. Agent rules live in one AGENTS.md. make setup also works on a host that has aqua. Build the workflow kit now by moving the existing workflow skills and PRD scripts into it. Leave docker-bootstrap, the other existing skills and the repository name untouched.

Rules: keep it simple. Build what Current design lists and add no control it does not list; where it is silent, take the simplest option and record the choice. You cannot run sbx here. Write the kit, make sandbox, the fetch targets, signing and the ruleset file from the proofs, do not claim they work, and list them under "Owner checks on the host". Do not push. Commit in small steps with conventional messages on the current branch. If the network policy blocks a host, name it and carry on.

End with a summary: what changed, the check outputs, the owner checks, and each choice you made. If a requirement cannot be met, or after 60 turns, stop and report what is left.
