# Handoff: rebuilding new_app_scaffolding_skills on Copier

Written 8 Dec 2026, last amended 12 Dec 2026 after thirteen answers from the owner: generated projects are `sbx` only, the optional workflow lives in the sandbox only, the skill scanner stays, the owner keeps pushing, a dedicated signing-only key signs the sandbox's commits, that key's agent reaches sandboxes through the machine-wide `sbx` setting, the agent works in clone mode, the commit hook and tools reach the clone through a setup step that the kit runs at creation, `make setup` itself installs every tool, push is to be designed as an optional kit on the GitHub App route and proven on a throwaway repository first, the sandbox's tools are built into the project kit's image, and the sandbox is not blocked from the hosts those tools came from. On 12 Dec, after an independent review, the owner adopted seven of its eight findings, which make the design smaller (decided item 20). Read Current design first: much of what follows describes the earlier, larger design. It also records the owner's two purposes for the project, their decision that both kits live in each scaffolded project, their requirements for agents, tooling, commits and signing, an earlier five-kit proposal, since replaced by two kits, and the results of five proofs and one smaller test: a kit proof run on 10 Dec, a signing proof run on 10 and 11 Dec, and, all on 11 Dec, a mount test, a clone-mode proof, a setup proof and an image-build proof. On 11 Dec the owner first said they lean toward letting the agent push, on the condition that its token is held to least privilege. After the research recorded under Push research they chose the route (decided item 17); the design so far and the owner's setup steps for the proof are under Push design. The same day they asked whether setup could be built into an image instead of run at creation. That was a question at first. The answer from the docs is under Image or creation-time setup. They then asked for a proof, which worked (Image-build proof), and after it they chose the image (decided item 18). Nothing has been built. On 12 Dec, at the owner's request, this file and the boundary map were placed under `planning/` on the project's `major-refactor` branch; no other file in the project has been changed. One draft file was written outside the project, a token helper for the push proof (see Push design). This records the decisions, the proposed design, what the proofs showed, and what is still unverified.

## Goal

In the owner's words: "scaffolding for starting new agentic coding projects in a security focused manner."

On 10 Dec the owner named the project's "two primary purposes":

1. "Allow me to manage my own coding projects in a secure manner with sandboxes, secure supply chain security, and other security best practices."
2. "Serve as a portfolio project for potential employers to see that I understand and can manage secure sandboxes, supply chain security, etc. and have a clear understanding of these concepts and their implementation."

Asking where the kits should live, they added: "I don't want to overcomplicate this with too much orchestration just yet." Read "just yet" as a deferral, not a permanent rule.

## Current design (12 Dec 2026)

The design after decided item 20. Where a later section disagrees, this wins. Anything not listed here is still open or left for build time.

- **Template:** one Copier template, with no tasks. A `stack` answer (none or Go) adds Go to `aqua.yaml`; there is no stack kit. Not confirmed: that Go from aqua needs nothing more in the sandbox.
- **Kits, in each project:** the project kit, always, and the workflow kit, optional. The project kit holds the tool image (decided item 18), the install hook that links the tools and runs `make setup`, and commit signing with the dedicated signing-only key. There are no separate stack, signing or push kits.
- **Agent:** one of Docker's workload kits (claude, codex or pi), pinned, working on its own clone (`--clone`).
- **Push:** the owner pushes. The agent does not, and the sandbox gets no GitHub credential. The push kit is deferred. The owner's fetch-and-review step is designed first: two `make` targets, run once end to end.
- **Commit hook:** a plain Git hook, installed by `make setup`, with no pre-commit framework. It runs one thing, `make project-precommit`. The skill scanner becomes one more line in `scripts/project-precommit`, beside the other staged checks (`scripts/skill-check --require-tools`). The owner asked on 12 Dec why it was separate. Nothing required it: the old template had added the scanner as a second entry in the pre-commit framework's config, not as a line in that script.
- **Skill scanner:** stays at commit time; the owner wants malicious skills blocked "as early as possible". It also stays in `make check` and in CI, as today. So `uv`, Python and the scanner stay in the tool image, and only the pre-commit package goes.
- **Network:** designed for Docker's default policy. A kit adds only hosts the default lacks. No deny-all step in the README, and no denies in a kit or on the create line.
- **GitHub settings:** one ruleset file for `main` in the baseline, which makes CI required, and one README step to import it. Not checked: whether rulesets are available on a free personal account.
- **Pins:** one place per pin, and a README line naming the ones bumped by hand.
- **Signing setup:** the owner's first test is the machine-wide `ssh.agentSocketPath` setting (decision 14).
- **From the review, not put to the owner:** agent rules in one `AGENTS.md` in the repo (decision 10); `claude` first, with `codex` and `pi` after the same smoke test; the workflow kit built later; a two-page spec with this file as its appendix.

## Next step

Not set. The owner has not said what the receiving agent should produce. They declined an offer that combined a written spec with a Boilerplate design, so whether they want a spec is unknown. Ask before changing anything in the project.

The kit proof that the previous agent proposed was run on 10 Dec 2026, after the owner upgraded `sbx`; see Kit proof. It covered one mixin on the `claude` agent. The owner then asked for a second proof, on signing ("Yes, run it"); see Signing proof. On 11 Dec the owner asked whether directories can be protected in a direct mount. A small mount test was run in answer (see Mount test), and they then chose clone mode (decided item 14). Asked "Do you want me to run a clone-mode proof next?", they answered "Yes, run it"; see Clone-mode proof.

Clone mode is the main path. The clone-mode proof ran it on `claude` with two mixins kept inside the repository. The kits, signing, a hook shipped by a kit, and the owner's fetch all worked there. The owner then chose how the commit hook and the tools reach the clone: a setup step that the kit runs at creation (decided item 15). Still open under clone mode: how the owner reviews and fetches once the sandbox has stopped (decision 13). Asked "Do you want me to run the setup proof next?", they answered "Yes, run it"; see Setup proof. It ran the agent template's real `make setup` from the kit at creation. Setup worked, and it showed one thing the design has to add: every tool must be downloaded during setup, or the agent's first commit fails. The owner then chose to put that in `make setup` itself (decided item 16). Not run: a started agent in a terminal.

In the same message the owner reopened push as a lean. Docs were read in answer and nothing was run; see Push research. Asked "Do you want push designed as an optional kit on the GitHub App route, proven first on a throwaway repository?", they answered "Yes, App route" (decided item 17). That approves the design and its order, proof first. It does not approve running the proof and it does not turn push on: fetch-only stays the default (decided item 13). More docs were then read, a token helper was drafted and tested offline, and the owner's setup steps were written down; see Push design. The proof waits on those steps, which only the owner can take (the repository, the app, its key, and storing the secret with `sbx`), and on their go-ahead, like every proof before it.

While that was under way the owner asked whether `make setup` has to run at sandbox creation, or whether it can be built into a Dockerfile so that the result is cached. Docs were read in answer; see Image or creation-time setup. Asked "Do you want me to run an image-build proof next?", they answered "Yes, run it"; see Image-build proof. It put the tool download into the project kit's image and ran `make setup` at creation with the download hosts denied. It worked on `claude`: a sandbox came up in 14 seconds where the setup proof took 58, with nothing downloaded for it, setup contacted no host, and the commit hook passed. It also showed where the image is built: in Docker Desktop on the host, outside `sbx`'s network policy. Asked "Do you want the tools in the kit's image, with `make setup` at creation left to link them and install the hook?", they answered "Yes, kit image" (decided item 18). That chooses a route. It does not ask for anything to be built, and it rests on one run under `claude`. Asked whether `make sandbox` should block each sandbox from the hosts its tools were downloaded from, the owner answered: "No, this is feeling like overengineering. We're just bootstrapping the sandbox, we don't need to block tool changes inside the sandbox" (decided item 19). They then wrote: "STOP SOLVING AND INVENTING PROBLEMS THAT DON"T EXIST!" Take that as a standing instruction: build what the owner asked for, and do not add controls, proofs or questions for problems they have not raised. The owner then asked for an independent review of the whole design. Its findings are under Independent review and wait for the owner; several would make the design smaller. Asked "Do you want to adopt the reviewer's smallest version as the design?", the owner agreed with every finding but one: the skill scanner keeps running at commit time (decided item 20). The design as it now stands is under Current design. Push is deferred, so the owner's setup steps for the push proof are no longer pending. Asked "Do you want me to rewrite this file as a short design document, with the proofs kept as an appendix?", the owner did not take it up; do not ask again unless they raise it. On 12 Dec the owner asked for a boundary diagram (`scaffolding-boundaries.html`, beside this file) and then for both documents to go under `planning/` on a new branch of the project. The branch is `major-refactor`: the owner had created it from `main` on 8 Dec, it held no commits, and it was already checked out, so it was used. The owner will implement the refactor with an agent in a `claude` sandbox, started from a launch command and a goal prompt given in chat. **For that agent:** read Current design first, then Decided by the owner. Everything from Kit proof onward is evidence and history; where it disagrees with Current design, Current design wins.

Also unproven and not asked for: `codex` and `pi`, a stack kit that installs a toolchain, and the machine-wide SSH setting, which the owner has chosen and which is the owner's step. Once the owner has set up the key, its agent and the setting, the first check is that a sandbox created and entered from ordinary shells sees only the signing key.

## Decided by the owner

1. Re-imagine the project "from the ground up".
2. **Copier is the core scaffolding tool.** The owner said they liked Boilerplate best apart from its missing update mechanism, then chose Copier. Inference by the previous agent, not the owner's words: updating already-generated projects matters to them.
3. Docker sandbox setup is central to scaffolding a new project.
4. **Generated projects are `sbx` only.** Asked "Must a generated project work fully for someone who does not use `sbx`?", the owner answered "No, sbx only". This also confirms that "Docker sandbox" means Docker Sandboxes (`sbx`).
5. Workflow skills are not built in. **The optional workflow lives in the sandbox only.** Asked "Must the optional workflow be enforced in CI, or is it enough that the agent has it inside the sandbox?", the owner answered "Sandbox only". So the workflow is delivered as a second kit and CI does not enforce the workflow's rules. With the kits in each project, the CI scanner job would still read the kit's skill files.
6. Keep the focus on supply-chain security, pre-commit hooks, and a security-focused baseline.
7. Simplify and remove over-engineering.
8. **The skill scanner stays.** After seeing the previous agent's pick to drop it from generated projects, the owner wrote: "I want to keep the skill scanner integrated somehow." How it is integrated is left open (decision 6).
9. **Both kits live in each scaffolded project, rendered by Copier.** The owner asked "Should they be their own repositories, or part of the projects that get scaffolded?" and, to "Do you want both kits rendered into each project by Copier?", answered "Yes, in each project". Their stated reason for keeping it simple: "I don't want to overcomplicate this with too much orchestration just yet."

10. **Three agents.** "I want to have sandboxes that can use three different coding agents: claude, codex, or pi."
11. **The sandbox carries the project's tooling.** "We also need to make sure they have all the necessary tooling to develop the project (go tools for go projects, rust for rust projects, and any other necessary tooling: browsers for browser use, etc.)."
12. **The sandbox makes Git commits, signed with the owner's SSH key.** "The sandboxes will need to be able to make git commits." "We will also need the sandbox to be able to make commits signed with my ssh key." On 10 Dec, asked "Do you want a dedicated signing-only key for the sandbox, or your everyday key?", they answered "Dedicated signing key". So the sandbox signs with a new key of the owner's, one that GitHub accepts for signing and not for login (decision 14). On 11 Dec, after the signing proof, asked "Do you accept the machine-wide setting as the route for the signing key?", they answered "Yes, machine-wide".
13. **The owner pushes; the sandbox does not.** At first torn ("I'm torn"), the owner wanted any push access to have "tight" boundaries and only least-privileged credentials. Asked "Do you want the sandbox to push, or to keep pushing yourself for now?", they answered "Keep pushing myself". So no GitHub credential is passed to the sandbox and the push kit is not built now. The least-privilege requirement stands for any credential added later. Whether the sandbox could still push through a forwarded SSH key is part of decision 14. On 11 Dec, after the setup proof, the owner wrote: "I'm feeling more and more like we should let the agent push, but only if we can severely limit what the token pushed into the container can do with absolute least privilege." That was a lean with a condition. They then chose how push is to be designed (item 17). This item is still the default: a project without the push kit works as described here, and no push kit exists yet.
14. **The agent works in clone mode.** On 11 Dec the owner wrote: "I want to keep exploring clone mode vs direct mount. It seems like we should be able to protect certain directories in direct mount, shouldn't we?" A mount test was run in answer (see Mount test). They had seen only part of its results when they wrote: "I changed my mind, let's just go with clone mode". So `make sandbox` creates the sandbox with `--clone`: the agent commits in its own clone, and its work reaches the host only as a branch the owner fetches (decision 13).
15. **The commit hook and the tools reach the clone through a setup step.** After the clone-mode proof the owner asked for the trade-offs between the two routes, "What is the most standard/common practice?" and "What requires the least bespoke over-engineering?" Asked "Do you want to go with the setup step, run by the kit at creation?", they answered "Yes, setup step". So the project kit gets an install hook that runs `make setup` in the clone, the same command a person runs on the host. No kit ships hooks or sets `core.hooksPath`. The setup proof ran it (see Setup proof).
16. **`make setup` installs every tool.** After the setup proof, asked "Should the full tool download go into `make setup` itself?", the owner answered: "I feel like make setup should install all the necessary tools at container creation/startup." So `make setup` downloads every pinned tool, and the kit's install hook runs it when the sandbox is created. How is the previous agent's detail, from what the setup proof ran: `aqua install` with no `-l`. Host and CI get the same full download. The previous agent's reading, not the owner's words: "creation/startup" means the kit's install hook, which runs once at creation, and not a command on every start. Whether `.tools` survives a stop and start was not run; the clone did in the clone-mode proof. Changed for the sandbox the same day by item 18: there the tools come from the kit's image, and creating a sandbox downloads nothing. This item still describes the host and CI.
17. **Push is to be designed as an optional kit on the GitHub App route, proven first.** Asked "Do you want push designed as an optional kit on the GitHub App route, proven first on a throwaway repository?", the owner answered "Yes, App route". By the question's wording that covers three things: the credential is a GitHub App's installation token, push is an optional kit, and a proof on a throwaway repository comes before anything is built. The previous agent's reading, not the owner's words: it approves the design and its order; it does not approve running the proof, and it does not turn push on for any project. Their condition from the same day is the test the design has to pass: "severely limit what the token pushed into the container can do with absolute least privilege". The fence on GitHub, the token helper and what the kit holds are the previous agent's details (see Push design). Deferred on 12 Dec: the owner's fetch-and-review step is designed first (item 20).
18. **The sandbox's tools are built into the project kit's image.** After the setup proof the owner asked: "Do we have to do it and sandbox creation, or can we just build it into a dockerfile that the sandbox uses, so that the result is cached on image build?" They had it proven (Image-build proof) and then, asked "Do you want the tools in the kit's image, with `make setup` at creation left to link them and install the hook?", answered "Yes, kit image". By the question's wording that covers two things: the project kit's image carries the tools, and `make setup` still runs at creation, where it links them into the clone and installs the commit hook. It changes item 16 for the sandbox only: nothing is downloaded when a sandbox is created. The previous agent's details from the proof, not the owner's words: the pin files and one download script in the kit's folder, the tools at `/opt/project-tools` with `.tools` in the clone as a link to it, and `make setup` staying the one command, which downloads everything on the host and in CI. Not part of the question: denying the download hosts for the sandbox, which came with the recommendation. The owner refused it afterwards (item 19). The previous agent's reading: the answer chooses a route and does not ask for anything to be built. The choice rests on one run under `claude`; `codex`, `pi`, and the download script on the Mac and in CI have not run.
19. **The sandbox is not blocked from the hosts its tools came from.** Asked "Do you want `make sandbox` to block each sandbox from the hosts its tools were downloaded from?", the owner answered: "No, this is feeling like overengineering. We're just bootstrapping the sandbox, we don't need to block tool changes inside the sandbox". So `make sandbox` and the kits carry no denies for those hosts, and a tool changed inside a sandbox may download. The owner then wrote: "STOP SOLVING AND INVENTING PROBLEMS THAT DON"T EXIST!" Read it as a standing instruction for this project: build what the owner asked for, and do not add controls, proofs or questions for problems they have not raised.
20. **The reviewer's smaller design is adopted, except that the skill scanner stays at commit time.** On 12 Dec, shown the eight findings of the independent review and asked "Do you want to adopt the reviewer's smallest version as the design?", the owner answered "I agree with all but this one", quoted finding 4 (run the skill scanner once, in CI), and added: "I want to block malicious skills as early as possible." What they agreed to, as the findings were put to them in chat: (1) push is deferred, and the owner's fetch-and-review step is designed instead, as two `make` targets run once end to end; this defers item 17 and does not cancel it; (2) two kits, not five: the project kit with signing folded in, and the optional workflow kit, with Go as a Copier answer that adds Go to `aqua.yaml`; (3) the pre-commit framework goes, and the commit hook stays as a plain Git hook; (5) the design targets Docker's default network policy, and the deny-all README step and the two GitHub denies come out; (6) one `main` ruleset in the baseline, with a README step to import it; (7) one place per pin; (8) the `ssh.agentSocketPath` setting stays the owner's first test. Refused: finding 4. The previous agent's reading of what follows from that, not the owner's words: the scanner runs at commit time as one more line in `scripts/project-precommit`, so the plain Git hook calls only `make project-precommit`; `uv`, Python and the scanner stay in the tool image, and only the pre-commit package goes; the scanner also stays in `make check` and in CI, as today. Not put to the owner in chat, and so still the reviewer's: agent rules in one `AGENTS.md`, `claude` first, the workflow kit built later, and a two-page spec. See Current design.

**Still open after these**

- Where `aqua`'s own version and checksum are pinned for the sandbox (decision 13). `make setup` installs the tools, but something has to install `aqua` first. With the kit image chosen (decided item 18) that is the kit's Dockerfile, as in the image-build proof. CI pins `aqua` as well, so there are still two places to bump.
- Sandbox sessions carry a placeholder `GH_TOKEN`. No `github` secret is stored with `sbx` on the owner's machine, so GitHub rejects it. By Docker's docs a stored one would let a sandbox reach GitHub as the owner, which bears on "the owner pushes"; not run (see Unverified).
- Push is deferred (decided item 20), so nothing under it is pending. Before that it was to be designed as an optional kit (decided item 17). Open under it then: everything the proof has to show, which needs the owner's setup steps and go-ahead first (Push design), and whether the owner turns the kit on for a project once it is proven.
- The sandbox's tools go in the project kit's image (decided item 18). Open under it: the README note that tool downloads happen at image build, outside the sandbox policy; the layout in the kit's folder, and CI following it; the base image pinned by digest; how old tool images and build cache get cleared; and `codex` and `pi`, where none of it has run.
- How the owner reviews and fetches the agent's branch is not designed (decision 13). It is the next thing to design: two `make` targets, run once end to end (decided item 20). The hook in the sandbox is not enforcement; CI and the owner's review are.
- Whether people also commit from the host (open decision 11).
- Nothing is set up yet for signing. The key, its agent and the `ssh.agentSocketPath` setting are the owner's steps, and the setting is untested (decision 14). The owner leans toward the 1Password SSH agent to hold the key ("might be a good option"); that is not decided.
- Closed on 12 Dec: the design targets Docker's default network policy (decided item 20).

## Independent review (11 Dec 2026)

The owner asked for "an independent reviewer focused on reviewing our overall design, researching it against best practices, checking for over-engineering, clean boundaries of responsibility, secure-but-sensible". A fresh agent that had not seen the conversation read this file and the current template, and read public docs. It ran nothing. **On 12 Dec the owner adopted findings 1, 2, 3, 5, 6, 7 and 8 and refused finding 4 (decided item 20).** The previous agent checked findings 3, 4 and 7 against the template's files, and they hold. It did not recheck what the reviewer took from Docker's and GitHub's docs (findings 1, 5, 6 and 8).

**Verdict.** The core is sound and follows documented practice: Copier with no tasks, a clone-mode sandbox, checksum-pinned tools in the kit image, the owner pushing. It is over-engineered at the edges: push, the five-kit split and the Python tooling carry most of the open questions and little of the protection. The everyday path has never been run with a started agent. This file is a log of amendments, not yet a design.

**Cut or simplify**

1. Defer push, and design the owner's fetch-and-review step instead: two `make` targets, run once end to end. Push needs a GitHub App, a private key, a token script and two rulesets for a feature that is off by default, while fetch and review have no design. This challenges the timing of decided item 17. Lost: unattended pull requests.
2. Two kits, not five: the project kit, with signing folded in, and the optional workflow kit. Go becomes a Copier answer that adds Go to `aqua.yaml`. Agent rules live in one `AGENTS.md` in the repo. Lost: dropping signing by leaving out a flag. Not confirmed: that Go from aqua needs nothing more in the sandbox.
3. Drop the pre-commit framework. Its config holds only two local `system` hooks. A plain Git hook that calls `make project-precommit` does the same. Lost: nothing in use. With finding 4 refused, the scanner is added to `scripts/project-precommit`, so the hook still calls one thing.
4. (Refused by the owner: "I want to block malicious skills as early as possible.") Run the skill scanner in one place: a CI job, rendered only where a project has skills. Today it runs in the commit hook, in `make check` and in its own CI job. With finding 3 this takes `uv`, Python and over half of the tool image out of the sandbox. Lost: scanning at commit time. The reviewer also cites the scanner's own published results as low for malicious skills without its LLM judge (7.7% at HIGH, for version 2.2.0; the template pins 2.0.13). Not rechecked.

**Real problems**

5. The host's network preset decides what a sandbox reaches; the kits do not. By Docker's docs `sbx policy init` works only before a preset is set, so the README's deny-all step fails on a machine already in use. Fix: design for Docker's default policy, let the kit add only hosts that are missing, and drop the deny-all step and the two GitHub denies (decision 15).
6. Nothing makes CI required on `main`. The ruleset sits inside the push design, and no row of the ownership table covers GitHub settings. Fix: one ruleset file in the baseline and one README step to import it. Not checked: whether rulesets are available for a free personal account's repositories.
7. Pins are duplicated and have no update path. aqua's version appears three times in `ci.yml` and again in the kit's Dockerfile; `aqua.yaml` is listed as repo-owned but moves into the kit's folder; the agent's digest and the base image are new pins bumped by hand. Dependabot covers Actions only. Fix: one place per pin, and a README line naming those bumped by hand.
8. Signing fails open without the host setting. With `ssh.agentSocketPath` empty, a sandbox uses the SSH agent of whoever creates or joins it (Signing proof). Fix: make that setting the owner's first test, as decision 14 already proposes.

**What it says should stay:** Copier with no tasks, a committed answers file and tagged releases; clone mode with fetch-only by default; tools built in the kit's Dockerfile with an install hook to finish setup; aqua with enforced checksums; sandbox-side signing with a signing-only key; the agent kit pinned by digest; no denies for the download hosts (decided item 19).

**The smallest version it proposes**

- One Copier template: the base plus a `stack` answer (none or Go).
- One project kit: the tool image, the `make setup` hook, and signing.
- `Makefile` targets: `setup`, `check`, `sandbox`, `sandbox-fetch`.
- Baseline: the aqua tools, Gitleaks, OSV-Scanner, actionlint, zizmor, the policy scripts, a plain Git hook, CI, Dependabot, `SECURITY.md`, and one `main` ruleset.
- `claude` first; `codex` and `pi` each after the same smoke test.
- Later and separately: the workflow kit with its scanner job, then push. (By decided item 20 the scanner does not move: it stays in the baseline, at commit time.)
- A two-page spec of this, with this file as its appendix.

**Sources it read:** [Docker: Git workflows for sandboxes](https://docs.docker.com/ai/sandboxes/workflows/git/), [Docker: local network rules](https://docs.docker.com/ai/governance/local/network-rules/), [Docker: sandbox credentials](https://docs.docker.com/ai/sandboxes/configuration/credentials/), [kit spec v3](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/SPEC-v3.md), [GitHub: managing rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/managing-rulesets-for-a-repository), [aqua: Renovate](https://aquaproj.github.io/docs/guides/renovate/), [skill scanner: measured results](https://github.com/cisco-ai-defense/skill-scanner/blob/main/docs/reference/measured-results.md). It read them through a summarising fetch tool, so their wording was not seen directly.

**Not checked by it:** `codex` and `pi`; that a signing-only key cannot log in; where `sbx` writes the agent kit's `CLAUDE.md`; aqua's and pre-commit's docs beyond the Renovate page; SLSA, which in its judgement applies only once a project ships artifacts.

## Boundary between Copier and the kit

**Changed on 12 Dec (decided item 20):** there are two kits, project and workflow, and GitHub settings get an owner: one ruleset file in the repo, imported by a README step. See Current design.

The owner said the boundary between Copier and Docker Sandboxes felt fuzzy. It is, in one zone: a kit can carry agent instructions, skills and install steps as well as network rules and credentials, so the agent-facing setup could live in either place.

The test for each item: does anything outside the sandbox read it? CI runs on GitHub, outside `sbx`, so whatever CI reads stays in the repo.

| Owner | Items |
|---|---|
| Repo, rendered by Copier | CI workflows, Dependabot, hook config, `aqua.yaml` (kept inside the project kit's directory in the image-build proof), `Makefile`, `SECURITY.md`, README, and the kit directories (decision 9) |
| Project, stack, signing and push kits (see Kit architecture) | Network rules, credentials, signing, toolchains, sandbox-side setup |
| Workflow kit (optional) | The five workflow skills and the PRD scripts |
| Either (open) | Baseline agent instructions (decision 10) |
| Not needed | Sandbox setups for people without `sbx`, such as a dev container or Claude Code's native sandbox settings |

- All eight baseline controls stay in the repo, because CI or a Git hook reads each of them. The skill scanner stays by the owner's decision. With the kits in each project, it scans the workflow kit's skills in each project that uses that kit; a project without the kit has nothing to scan until someone adds a skill (decision 6).
- `aqua.yaml` stays in the repo because CI installs from it. The kit should not carry a second tool list. Since decided item 18 the sandbox's tools are built into the project kit's image from that same list. In the image-build proof the list sat in the kit's own folder, `kits/project/aqua.yaml`, because a kit's build reads only that folder; the `Makefile` pointed there, and CI would read it there too. That placement is the previous agent's, not the owner's.
- Copier's scope narrows, but it stays the update path for everything CI reads.
- **This depends on v3 kits.** Only under the v3 kit spec do kit skills and instructions reach the agent without being written into the working tree when a sandbox is created. A v2 kit places skills under `files/workspace/`, which is the repo, and v3 cannot mix with v2. With the kits in each project, the kit's source files are in the repo, inside the kit directory; that is separate from where they land in the sandbox. The proof on `sbx` v0.56.0 confirmed that a v3 mixin runs on the built-in `claude` agent and that `sbx` writes nothing into the workspace (see Kit proof).

Proposed by the previous agent. The owner saw this boundary in chat and then chose the kit for the workflow, but has not commented on the rest.

## Kit architecture

**Superseded in part on 12 Dec (decided item 20):** two kits, project and workflow. Signing folds into the project kit, Go becomes a Copier answer, and the push kit is deferred. What follows is the earlier five-kit proposal, kept as the record.

Proposed by the previous agent on 10 Dec after the owner asked about "the architecture and abstraction boundaries of the kits" and whether "some of this should be defined in different composable kits". Not yet confirmed. The owner's "Yes, in each project" (decided item 9) was given when there were two kits, project and workflow; placing the stack, signing and push kits in each project as well is the previous agent's extension of that answer. Three proofs ran mixins on `claude`: a baseline one, a signing one, and then a project mixin and the signing mixin together in clone mode (see Kit proof, Signing proof and Clone-mode proof). Everything else here rests on the docs, the kit spec, Docker's example kits and the published kit descriptors (see Verified facts), and has not been run.

**How `sbx` composes kits**

- A sandbox is exactly one workload kit, which is the agent, plus any number of mixin kits. A mixin's files are laid over the workload's filesystem, and its declarations (network rules, credentials, skills, instructions, hooks) merge with the workload's.
- Mixins are added with repeated `--kit` flags. Order comes from each kit's `provides` and `requires`, not from flag order.
- A kit set publishes a combination as one reference, but a set lists registry references only. With the kits kept in each project, composition is the `--kit` flags in `make sandbox`.
- Grants only add up. Network allow entries union and a deny wins. SSH-agent grants merge to the widest. Two kits that declare the same credential service conflict. So a mixin can add to what the agent kit grants, and cannot take any of it away.
- A sandbox keeps the kits it was created with. Changing a kit affects only sandboxes created afterwards. The proof confirmed this for a local kit.

**Rule for the split:** one kit per grant the owner would switch off or review alone. No kit of ours names an agent.

| Kit | Kind | Written by | When | Holds |
|---|---|---|---|---|
| `claude`, `codex` or `pi` | workload | Docker, `docker.io/sbx/<name>`, pinned by digest | Exactly one | The agent, its model API hosts and credential, its skills directory and instruction file |
| project | mixin | Template | Always | A Dockerfile that downloads `aqua` and every pinned tool when the image is built (decided item 18); an install hook that links those tools into the clone and runs `make setup`, which there installs the commit hook (decided items 15 and 18); notes for the agent about the sandbox (decision 10); the project's own extra domains. From the image-build proof, and the previous agent's detail: the kit's folder also holds the pin files and the download script, since a kit's build reads only its own folder |
| stack (Go first) | mixin | Template | One per stack answer | The toolchain and that ecosystem's registry hosts |
| signing | mixin | Template, close to Docker's `git-signing` example | Always | Git identity (`git-identity@1`) and commit signing through the SSH agent (`ssh-agent@1`). No network |
| push | mixin | Template | Optional and off by default. To be designed on the GitHub App route and proven first (decided item 17). Not built | An HTTPS push address for the clone and notes for the agent on which branches it may push. The credential is a secret stored with `sbx` for the one sandbox and made by a command on the host; whether the kit also declares a credential or a deny for `api.github.com` is open until the proof (see Push design) |
| workflow | mixin | Template | Optional | The five skills and the PRD scripts |

- Design the project, Go and signing kits first. Rust and a browser are new scope from decided item 11; record them as later stack answers. Docker publishes an `sbx/playwright` mixin that a browser kit could use or copy.
- The agent kits differ in what they ship, so no mixin may assume a runtime. All three have Git, `gh`, Make, Docker, `jq`, `ripgrep` and an SSH client. `claude` and `codex` also have Python and `uv`; `pi` has Node and npm instead. None has Go, Rust or a browser.
- The agent kit decides where skills and instructions land, so the workflow kit and the baseline instructions stay agent-neutral: skills go to `/home/agent/.claude/skills` under `claude` and `/home/agent/.agents/skills` under `codex` and `pi`; the instruction file is `CLAUDE.md` or `AGENTS.md`.
- The built-in names `claude` and `codex` resolve to the `latest` tag, which moves, and a newer agent kit can grant more than the one reviewed. Pin all three by digest in `make sandbox`. During the signing proof the digest behind `claude` changed within about five hours, and a digest reference with `--pull never` created sandboxes from the cached image.
- The published `pi` kit wires Anthropic as its only model provider.

**Signing**

- The spec has the exact grant: `ssh-agent@1` with `unrestricted: false` and `sign: [git]` lets the sandbox make Git signatures and nothing else. The private key stays on the host.
- That bound does not hold under the current `claude` and `codex` kits. The signing proof confirmed it for `claude`: with a mixin that asked for `sign: [git]` only, the sandbox still signed in another namespace. Both request `ssh-agent@1` with `unrestricted: true` themselves, and merged grants take the widest. `pi` 1.8.0 does not request the SSH agent.
- Under `codex` it may go further. Its kit also allows `github.com:443`. The spec page says "Port suffixes are ignored for allow-list membership", which would let the sandbox reach GitHub over SSH and log in with any key the forwarded agent holds. But Docker's own `github-ssh` example adds `github.com:22` and calls the grant "the host and port", which points the other way. Unresolved in the spec. In the signing proof, under `claude` on the machine's default policy, port 22 on `github.com` was closed and `ssh.github.com:443` was reachable. The owner's choice of a dedicated key (decision 14) does not depend on it. On the owner's machine the question is wider than `codex`: the machine's own policy allows `github.com:443` and `ssh.github.com:443` for every sandbox, and `sbx policy check` denies `github.com:22` (see Verified facts).
- So the limit has to sit on the host, and the owner chose it (decided item 12): forward an SSH agent that holds only a dedicated key, added to GitHub as a signing key and not as an authentication key. Whatever a kit requests, the sandbox can then only sign, with a key that logs in nowhere. This is a host-side step and a README entry, not something a kit can do. The signing proof ruled out doing it per sandbox, because a sandbox uses the SSH agent of whoever entered it last. The owner chose the machine-wide `sbx` setting (`ssh.agentSocketPath`) on 11 Dec. It is untested (decision 14).
- A signature made with that key says the commit was signed through the dedicated agent: by a sandbox that was handed it, or by any process on the host that can reach it. It does not say the owner reviewed it. If the owner signs their own commits with another key, the two kinds of commit can be told apart.

**Commits and push**

- Decided: the owner pushes by default (decided item 13), and push is to be designed as an optional kit on the GitHub App route, proven first (decided item 17). The layers below are the earlier sketch. Push research corrects layers 1 and 2, and Push design holds the current shape.
- Committing needs no credential. Pushing does.
- Without push: in clone mode (`sbx run --clone`), which the owner chose on 11 Dec, the agent commits in its own clone, the host fetches from a `sandbox-<name>` remote, and the owner pushes. No GitHub credential comes near the sandbox. The forwarded SSH agent is the exception to watch (decision 14): the signing proof showed that path open as far as GitHub's key login.
- With push, three layers, in the push kit and on GitHub:
  1. A credential for this one repository with Contents write only, stored for this sandbox only (`sbx secret set <service> --sandbox <name>`). The proxy injects it; it never enters the VM. First written as a fine-grained token; the owner then chose a GitHub App's installation token (decided item 17). The service name is open: `github` is a built-in service that Docker's docs map to six domains including `api.github.com`, and the docs suggest storing the full `gh auth token` under it. A service name of the kit's own would avoid both, but it may not be buildable: Git over HTTPS wants Basic auth, the kit spec's example for it uses `scheme: basic`, and Docker's credentials page says `sbx` does not use `inject[].scheme` in v3 kits.
  2. A `network-policy@2` rule that allows only this repository's Git paths on `github.com`, and no `api.github.com`. A token that can push can also merge a pull request through the API, so the API stays closed. In doubt after 11 Dec: setup needs `api.github.com` during install for aqua's attestation checks, so the host can only be closed at runtime, and whether a kit can do that was not run.
  3. On GitHub: `main` requires a pull request and signed commits, with no bypass. With an app as the pusher this can go further: a ruleset that lets the app create and update only branches under one prefix (Push research).
- The path bound in layer 2 does not hold under `codex`, whose kit already allows all of `github.com` and `api.github.com`. It does not hold on a machine with `sbx`'s default policy either, which allows both for every sandbox (decision 15). Two limits remain there, by the spec's rules: the token's own scope, and the credential's `inject` list, which names `github.com` only, so calls to `api.github.com` go out without the token. The second is in doubt after 11 Dec: such a kit may not be buildable in `sbx` 0.56, and the documented built-in `github` service sends the token to `api.github.com` too (Push research). With an app as the pusher, a third limit is GitHub's own ruleset.
- "Main is protected" is not enough by itself: in a repository with no required reviewer, anything that can push a branch and reach the API with the same token can merge its own pull request.

## Kit proof (run 10 Dec 2026)

Run by the previous agent on `sbx` v0.56.0, after the owner's Homebrew upgrade finished. With the signing proof below, this is the only part of this document that was run and not only read.

**Setup**

- One throwaway sandbox named `kit-proof`: the built-in `claude` agent plus one local v3 mixin, with an empty scratch folder as the workspace.
- It was created with `sbx create` and never attached to or given a prompt. Stdin was closed, `SSH_AUTH_SOCK` was unset, and `--skills off` kept the host's shared skills store out.
- Whether the `claude` process itself ran is not known. The agent kit's own install hook runs `claude mcp add`, and afterwards the sandbox held `~/.claude/.credentials.json` and an OAuth lock file. The file was not read. By the kit's descriptor it holds placeholders that the proxy swaps for the owner's stored Anthropic sign-in.
- The two test hosts were denied by the machine's policy beforehand (`sbx policy check network`), so only the kit's rule could open them. The machine's own policy allows 195 hosts for every sandbox (see Verified facts); `sbx policy ls kit-proof` showed 197 once the two kits' rules were added.
- Removed afterwards: the sandbox, and the ten cached images the proof left (`sbx template rm --force`, each by its tag). `sbx ls` again shows only the owner's three sandboxes, which were not started or changed. No policy row, pending approval or volume remains.
- The logs are in `/private/tmp/claude-501/s/350739250482/scratchpad/kit-proof/logs`, a temporary folder that may be gone.

The mixin was `baseline/baseline.yaml`, beside a `baseline.dockerfile` that holds `FROM scratch` and `COPY skills/prd /usr/share/baseline-skills/prd`:

```yaml
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Proof baseline
description: Throwaway kit to test what sbx accepts from a local v3 mixin

capabilities:
  - type: com.docker.sandbox/network-policy@2
    config:
      runtime:
        allow:
          - example.org

  - type: com.docker.sandbox/agent-skill@1
    config:
      path: /usr/share/baseline-skills/prd

  - type: com.docker.sandbox/lifecycle@1
    config:
      install:
        - command: "date -u > /var/tmp/kit-proof-install-marker"
          description: Write a marker so the proof can see the install hook ran

  - type: com.docker.sandbox/agent-context@1
    optional: true
    config: &ctx
      content: |
        # Proof baseline

        Run make check before every commit.

  - type: com.docker.sandbox/agent-context@2
    optional: true
    config: *ctx
```

Commands: `sbx kit validate ./baseline`, then `sbx create --name kit-proof --skills off --kit ./baseline claude <folder>`, then `sbx exec kit-proof …` to look inside.

**Results**

| Checked | Result |
|---|---|
| Build and validation | `sbx kit validate ./baseline` built the kit in 8 seconds and reported it valid. With `--offline` it still fails ("this load path has no kit builder configured"), so validation needs the running `sbx` daemon |
| Builder sandbox | Not created. `sbx kit builder status` still read "not created" after both builds. The kit's Dockerfile only copies files; one that runs commands was not tried. Explained on 11 Dec: with a `docker` command on `PATH`, `sbx` builds a local kit in Docker Desktop on the host (Image-build proof) |
| Composition | `sbx create` reported "assembling kit image from 2 kits". The name `claude` resolved to `docker.io/sbx/claude:latest`, and the output printed the digest it used |
| Skill | A link at `/home/agent/.claude/skills/prd` that points to the kit's folder in the image. The files are owned by root, and the `agent` user could not write to them |
| Instructions | Written to `/home/agent/.claude/kits-agent-context/baseline.md`, not into `CLAUDE.md`. `CLAUDE.md` gained a "Kits" section that lists the kit by display name and description and tells the agent to read that file "only when a kit becomes relevant to your task" |
| Install hook | Ran once at creation, as root, after the agent kit's own four hooks. Its marker file was there |
| Network rule | The kit's host answered (HTTP 200). Two hosts outside the kit were refused (403). `sbx policy check network --sandbox kit-proof` named the deciding rule `kit:kit-proof`. `sbx policy ls` shows a kit's rules as a policy of source `kit` scoped to its sandbox; the three existing sandboxes each have one. The rule was a plain host entry; method and path bounds were not tried |
| Blocked requests | Each refused host became a pending approval (`sbx policy approval ls`) that offers allow or dismiss. None was answered. An approval for `_http._tcp.gateway.docker.internal:443` also appeared at creation, before any test request; its cause was not looked into |
| Kit widened, sandbox kept | A second host added to the kit on disk changed nothing in the existing sandbox, also after a stop and start |
| Kit widened, sandbox removed and created again | `sbx` rebuilt the kit and created the sandbox with no prompt and no refusal. No approval was pending for the kit's hosts; the gateway one came back. The new host was reachable. A sandbox keeps the kit it was created with, so removing and creating is the only way to apply a changed kit, and `sbx` then has no earlier grant to compare with |
| Workspace | Mounted at the same absolute path as on the host. `sbx` wrote nothing into it |
| SSH agent | Inside, `SSH_AUTH_SOCK` was not set and `ssh-add -L` found no agent. No search for a socket file was made. `SSH_AUTH_SOCK` was unset on purpose in the shell that ran `sbx`, and no run was made with it set. So this says nothing about the default case, or about why there was no agent. The signing proof explains it: no agent was supplied when the sandbox was created |
| Git identity | `git config --global` had no `user.name` and no `user.email` |
| Volumes | None retained |
| `sbx kit inspect` | For the local kit and for `docker.io/sbx/claude:latest` it printed name, arguments, image digest, entrypoint and environment, and no capabilities, also with `--resolved`. It does not show what a kit grants |

**What it changes in the design**

- The kit route works for `claude`: a skill, instructions, a hook and a network rule all reached the sandbox from a kit folder, and nothing was written into the workspace.
- `sbx` did not act as a guard for a local kit's network rule, skill, hook or instructions: it created the sandbox without asking, the first time and after the kit was widened. Credentials are a separate case: by the docs a kit's credential needs the user's approval, and the proof kit declared none. Caveat: stdin was closed, and `make sandbox` runs in a terminal. But `sbx template rm` refused outright when it needed a confirmation it could not ask for, and `sbx create` did not refuse. So the review has to happen before a kit is used: clone mode, which the owner chose on 11 Dec (decision 13), or a guard on the kit directories (decision 9).
- Kit instructions are read on demand, so rules the agent should always have in view cannot rest on them. The recommendation in decision 10 changed because of this.
- By the help text, answering a pending approval makes a persistent grant for that sandbox. That grant is `sbx` state, not part of the kit, so what a sandbox may reach can then differ from what the repo says. None was answered in the proof.
- `make sandbox` can pin the agent kit by the digest that `sbx create` prints.
- Kits do not decide reach on the owner's machine today. Its own policy already opens 195 hosts to every sandbox, among them GitHub, the package registries and the model APIs (see Verified facts and decision 15).
- For the stack kits, a lead: all three published agent kits allow `deb.debian.org` and `dhi.io` at runtime, and their own instruction text says packages install with `sudo apt-get` and that the DHI repository carries versioned toolchains, naming `golang-1.26` and `nodejs-24`. A stack kit could install from there. Untested, and a different trust path from Aqua's checksums.
- The same instruction text says `sudo` needs no password. The mount test on 11 Dec saw it under `claude`: `sudo -n true` succeeded for the `agent` user. So file ownership inside the VM keeps nothing from the agent, including the root-owned skill files above; the boundary is the VM and the proxy. Nothing else was run as root.

**Not covered**

- `codex` and `pi`, and more than one mixin at once. The clone-mode proof later ran two mixins at once.
- A started agent (`sbx run`) and an interactive terminal.
- The default SSH-agent case, and `ssh-agent@1`, `git-identity@1` or `credential@1` declared by a mixin. The signing proof later covered the first three with throwaway agents; `credential@1` is still not covered.
- Clone mode, which the owner chose on 11 Dec. Every result here is from a direct mount. The clone-mode proof covered it later.
- The default `--skills` mode, startup hooks and install-phase network rules.
- A kit whose Dockerfile runs commands, such as a toolchain install. Run later with the baseline tools; see Image-build proof.
- The skill scanner on a kit's skill folder.

## Signing proof (run 10 and 11 Dec 2026)

Run by the previous agent on `sbx` v0.56.0 after the owner chose a dedicated signing key and answered "Yes, run it".

**Setup**

- Two throwaway ed25519 keys, each alone in its own throwaway SSH agent ("agent 1" and "agent 2"), all in the scratch folder. Every `sbx create` and `sbx exec` had `SSH_AUTH_SOCK` set to one of the two or unset. The other `sbx` calls (`stop`, `ls`, `rm`, `policy`, `volume`, `template`) ran with the shell's own variable, which names the Mac's default agent socket. The checks made after those calls still showed only throwaway keys, so `sbx stop` and `sbx ls` did not re-point a sandbox.
- Each check compared key fingerprints only and printed no key list. No key other than the two throwaway keys was seen in any sandbox.
- Four throwaway sandboxes, none attached to or given a prompt:

  | Sandbox | Kits | Agent on the creating shell |
  |---|---|---|
  | A | `claude` plus the signing mixin below | Agent 1 |
  | B | `claude` plus the signing mixin | None. Creation was refused |
  | C | `claude` alone, pinned by digest | None |
  | D | `claude` alone, pinned by digest | Agent 1 |

- Removed afterwards: the three sandboxes that existed, seven cached images, both agent processes and both private keys. `sbx ls` again shows only the owner's three sandboxes, which were not started or changed. No pending approval or volume remains, and `ssh.agentSocketPath` is still empty.
- This went beyond what the owner was told beforehand, which was one key, one agent and one sandbox. It used two keys and two agents, made four create attempts, made two SSH connection attempts to GitHub from inside sandbox A, and let `git-identity@1` copy the owner's Git name and email into sandbox A. A pull of a newer `claude` image also started and was stopped.
- As in the kit proof, the `claude` kit's own setup ran in each sandbox and tied it to the owner's stored Anthropic sign-in through the proxy.
- The run took hours of wall time. After the Mac slept, `sbx` commands stalled for minutes with "docker login service unavailable: the host is not fully awake", and one `sbx create` hung and was stopped and retried.
- The logs are in `/private/tmp/claude-501/s/350739250482/scratchpad/sign-proof/logs`, a temporary folder that may be gone.

The signing mixin, `signing/signing.yaml`, with no Dockerfile:

```yaml
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Proof signing
description: Throwaway kit to test Git commit signing through a forwarded SSH agent

capabilities:
  - type: com.docker.sandbox/git-identity@1
    optional: true
    description: Attribute commits to the user's Git identity

  - type: com.docker.sandbox/ssh-agent@1
    description: Sign git commits with the forwarded SSH key
    config:
      phase: runtime
      unrestricted: false
      sign: [git]

  - type: com.docker.sandbox/lifecycle@1
    config:
      install:
        - command: |
            set -eu
            git config --system gpg.format ssh
            git config --system gpg.ssh.defaultKeyCommand 'ssh-add -L'
            git config --system commit.gpgsign true
          description: Set Git signing defaults for every user in the sandbox
```

**Results**

| Checked | Result |
|---|---|
| Signed commit | In sandbox A, entered with agent 1, a plain `git commit` in the mounted workspace was signed without `-S`. On the host, `git verify-commit` with an allowed-signers file holding key 1 reported a good `git` signature; against key 2 it failed |
| Git identity | `git-identity@1` set `user.name` and `user.email` in the sandbox. The values were not read |
| Whether a sandbox has an agent at all | Fixed when it is created. A and D, created from a shell with an agent, had a socket at `/run/ssh-agent.sock`. C, created with none, had no socket, and entering it later with agent 1 did not add one |
| Which agent the socket reaches | The one of whoever entered last. A was created with agent 1; entering it with agent 2 made the sandbox offer key 2, and entering with agent 1 switched it back. An entry with no agent left the last one in place, and the last one survived a stop and start |
| The `claude` kit's own request | Granted with no prompt and no refusal. Stdin was closed on every create, and a terminal was not tried. D, with no kit of ours, got the socket and signed in the `git` namespace and in another one (`file`) |
| The mixin's `sign: [git]` bound | Did not hold under `claude`: in A, a signature in the `file` namespace succeeded |
| Required agent, none supplied | `sbx create` refused B: "com.docker.sandbox/ssh-agent@1 is not available on this host" |
| GitHub's SSH login | From A, `ssh -p 443 git@ssh.github.com` answered "Permission denied (publickey)": the sandbox reached GitHub's SSH service as far as its key login. That it offered the forwarded key is expected, not seen; no verbose output was taken. The throwaway key is registered nowhere, so the login could only fail. `ssh -p 22 git@github.com` was closed before any login and left pending approvals for port 22 |
| Pin by digest | `sbx create … docker.io/sbx/claude@sha256:<digest>` with `--pull never` created C and D from the cached image |
| `latest` moves | The name `claude` resolved to one digest when A was created and to a different one about five hours later |
| Mixin without a Dockerfile | Validated and composed |

**What it changes in the design**

- The signing kit works as designed: `ssh-agent@1`, `git-identity@1` and three Git settings, with no image of its own. Keep its agent request required, so that a sandbox created without an agent is refused and never commits unsigned without notice.
- Handing the dedicated agent to one sandbox through `SSH_AUTH_SOCK` is not a limit. An `sbx exec` from a shell with another agent pointed the sandbox at that agent, also for later entries that supplied none, and it stayed so across a stop and start. An entry from an ordinary shell, whose agent is the everyday one, is expected to do the same; that was left untried on purpose. The machine-wide `ssh.agentSocketPath` is the only candidate left (decision 14). It was not run, and it is the owner's step. The owner chose it on 11 Dec.
- The risk named after the kit proof is now shown up to its last step. A plain `claude` sandbox created from a shell that has an SSH agent gets unrestricted use of that agent with no prompt (stdin was closed; a terminal was not tried), and GitHub's SSH login is reachable from it on port 443 under the machine's default policy. This says nothing about the owner's three existing sandboxes, which run older template images. The one step not run is a login with a key GitHub accepts, which must not be tried with the owner's key. On macOS a shell has an agent socket by default; whether the owner's agent holds a key was not looked at.
- A sandbox created with `SSH_AUTH_SOCK` unset never gets an agent. That is a way to keep keys from a sandbox that does not need to sign.
- Pin the agent kit by digest. `latest` moved during one night.

**Not covered**

- The machine-wide `ssh.agentSocketPath` setting, including whether it overrides the variable of a shell that enters later.
- Whether `sbx` enforces a bounded grant at all when no kit asks for unrestricted use. That needs a workload such as `pi`, which does not request the agent.
- `codex` and `pi`, a started agent (`sbx run`) and an interactive terminal.
- Clone mode, which the owner chose on 11 Dec. The signed commit was made in a direct mount and verified in the host checkout. In clone mode the commit sits in the agent's clone and reaches the host by a fetch. The clone-mode proof later ran that: commits in the clone were signed, and verified on the host after a fetch.
- Whether GitHub shows such a commit as verified. That needs the real key and account.

## Mount test (run 11 Dec 2026)

The owner asked: "It seems like we should be able to protect certain directories in direct mount, shouldn't we?" This test ran `sbx`'s read-only paths inside a read-write workspace. It is smaller than the proofs, and the owner chose clone mode after it, so it now matters mainly as the record of why direct mount was set aside.

**Setup**

- `sbx` v0.56.0. One throwaway sandbox, `claude` at `latest`, no mixin, `--skills off`, stdin closed, `SSH_AUTH_SOCK` unset on every call. It was made with `sbx create` and entered with `sbx exec` only; the agent was never attached or prompted.
- `latest` resolved to `sha256:b5b49f12…`, the third digest seen for `claude` since 10 Dec.
- Workspace: a scratch Git repository, mounted read-write. Eight paths inside it were passed as extra `:ro` arguments. Five sat directly in the workspace root: `kits/`, `.github/`, `sandbox/`, `rootalt/` and the file `Makefile`. Three sat under a writable parent: `.git/hooks/`, the file `.git/config`, and `docs/nested/`.
- Results were judged on the host, against checksums taken before the sandbox was created.
- The sandbox and its cached image were removed afterwards. The owner's three sandboxes were not touched. Logs are in the previous agent's scratchpad under `mount-proof/logs/`, which is temporary.

**Results**

| Question | Result |
|---|---|
| Does `sbx create` accept read-only paths inside the read-write workspace? | Yes. All eight were accepted and listed as `(ro)` under the `(rw)` workspace. Inside, each was its own read-only mount on top of the workspace mount. |
| Can the sandbox's normal user change a read-only path in the workspace root? | No. In `kits/`: append, create, delete, and renaming the directory were refused. For `Makefile`: append, replace by rename, and delete were refused. Writes in `.github/`, `sandbox/` and `rootalt/` were refused. The host files were unchanged. |
| Can it change a nested read-only path in place? | No. Creating `.git/hooks/pre-push`, appending to `.git/config`, `git config --local`, and writing in `docs/nested/` were refused. |
| Does ordinary work still go through? | Yes. A write under `src/` and a `git commit` succeeded with `.git/hooks` and `.git/config` read-only. The commit was in the host repository afterwards. |
| Does a read-only path under a writable parent hold? | **No.** `mv docs docs.moved` succeeded, and a new `docs/nested/protected.txt` with other content was written. On the host, that path then held the new content. Docker's docs say the same of an environment file in a subdirectory: it "can still be replaced by renaming its parent directory". |
| Can `.git` be moved aside? | Yes. `mv .git .git.moved` and the move back both succeeded. Building a new `.git` with other hooks or config was not run. By the row above it is expected to work. |
| Do the root-level paths hold after a restart? | Yes, for the three checked. `sbx exec` reported starting the sandbox before the third entry, so it had stopped since the second; the test did not stop it, and the cause was not looked at. After that, writes to `kits/`, `Makefile` and `sandbox/` were still refused. |
| Do they hold against root in the sandbox? | **Not run.** `sudo` needs no password (`sudo -n true` succeeded). The step that would have tried, as root, to undo the read-only mounts was refused by the previous agent's own permission check and was not retried. |

**What this changes**

- The answer to the owner's question is "partly". `sbx` can hold chosen paths read-only in a direct mount, one argument per path on the launch line. In this test that held only for paths directly in the workspace root, and only the sandbox's normal user was tried. The agent can become root whenever it wants, because `sudo` needs no password. So the test does not show that these paths hold against the agent.
- `.git/hooks` and `.git/config` cannot be covered. `.git` has to stay writable for commits, and anything under a writable parent can be replaced. Those are the files that run on the host when the owner uses Git in that checkout, for example a `pre-push` hook when they push.
- It is a list of named paths, so anything not on the list is open: a new script, a new workflow file, a new directory the owner later runs something from.
- The list sits on the `make sandbox` line. `Makefile` can be on the list, as it was here.
- A read-only path is also one the agent cannot work on. It could not propose a change to a kit or a workflow.
- Still usable in clone mode: extra workspaces are always mounted directly, and can be read-only, for example reference material.

**Not covered**

- Anything as root in the sandbox.
- `codex` and `pi`, and a started agent (`sbx run`).
- Clone mode itself. See Clone-mode proof.

## Clone-mode proof (run 11 Dec 2026)

The owner chose clone mode and then asked for this proof ("Yes, run it"). It ran the parts of the design that no earlier proof had: `--clone` with kits, signing in the clone, a commit hook in the clone, and the owner's fetch.

**Setup**

- `sbx` v0.56.0. One throwaway sandbox, `claude` at `latest` (`sha256:b5b49f12…`, as in the mount test), stdin closed, `--skills off`.
- Command: `sbx create --name clone-proof --clone --skills off --kit <repo>/kits/project --kit <repo>/kits/signing claude <repo>`. It was entered with `sbx exec` only. The agent was never attached or prompted. Nothing was run with `sudo`, and no network test was made.
- Two fresh throwaway ed25519 keys, each alone in its own throwaway SSH agent. The sandbox was created and entered with agent 1, or with no agent. The owner's own agent was never passed.
- Workspace: a scratch Git repository with one commit on `main` and both kits committed inside it under `kits/`, as the design has them. Also on the host: an uncommitted edit to a tracked file, an ignored fake `.env`, an ignored `.tools/` file, a `pre-commit` hook in `.git/hooks`, and an `origin` remote on a host name that does not exist. Nothing was fetched from or pushed to that `origin`.
- Kits: the signing mixin from the signing proof, unchanged, and the project mixin below.
- The host was judged by checksums of its working tree, its hooks and its `.git/config`, taken before the sandbox was created and after each step.
- Removed afterwards: the sandbox, its images, both agents and both private keys. The owner's three sandboxes and the machine's settings were not touched. Logs are in the previous agent's scratchpad under `clone-proof/logs/`, which is temporary.

The project mixin, `kits/project/project.yaml`. Its Dockerfile is `FROM scratch` with one line, `COPY hooks /usr/share/clone-proof-hooks`, and the hook it copies logs each run and refuses a commit that stages a file named `BLOCKME`.

```yaml
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Clone proof project kit
description: Throwaway kit to test kits, hooks and commits in clone mode

capabilities:
  - type: com.docker.sandbox/lifecycle@1
    config:
      install:
        - command: |
            set -u
            {
              echo "user=$(id -un) uid=$(id -u)"
              echo "WORKSPACE_DIR=${WORKSPACE_DIR:-<unset>}"
              echo "pwd=$(pwd)"
              if [ -n "${WORKSPACE_DIR:-}" ]; then
                echo "workspace dir exists: $([ -d "$WORKSPACE_DIR" ] && echo yes || echo no)"
                echo "workspace .git exists: $([ -e "$WORKSPACE_DIR/.git" ] && echo yes || echo no)"
                echo "workspace entries: $(ls -A "$WORKSPACE_DIR" 2>/dev/null | tr '\n' ' ')"
              fi
              echo "source mount exists: $([ -d /run/sandbox/source ] && echo yes || echo no)"
            } > /var/tmp/clone-proof-install.txt 2>&1
            git config --system core.hooksPath /usr/share/clone-proof-hooks
          env: [WORKSPACE_DIR]
          description: Record what an install hook sees and point Git at the hooks this kit ships
```

**Results**

| Question | Result |
|---|---|
| Does `--clone` work with two local mixins kept inside the repository? | Yes. Both validated. `sbx create` reported "assembling kit image from 3 kits", ran both install hooks, and printed `Remote: sandbox-clone-proof` and the source mount as read-only. It asked nothing (stdin was closed). No builder sandbox was created. This was also the first run with two mixins at once. As in the kit proof, one network approval for the sandbox's gateway was pending after creation. It was never answered, and it was gone once the sandbox was removed. |
| Where is the clone? | At the same absolute path as the host repository, on the sandbox's own disk and not on a host mount. `WORKSPACE_DIR` and the starting directory of `sbx exec` are that path. |
| What does the clone hold? | The committed state only: `main` at the host's commit, with a clean status. It had no uncommitted host edit, no `.env`, no `.tools/` and no host `pre-commit` hook. Both kit directories were there, being tracked files. |
| Which remotes does the clone have? | `origin`, with the host repository's URL. |
| What can the sandbox see of the host folder? | Everything in it, read-only, at `/run/sandbox/source`: the fake `.env`, `.tools/` and the uncommitted edit were all readable. As the normal user, four writes there were refused: a file append, a new file, a new hook in `.git/hooks`, and an append to `.git/config`. Root was not tried. |
| What does a kit's install hook see? | It ran once, as root, with the clone already in place: `WORKSPACE_DIR` was set, and the clone's `.git` and tracked files were there. Its own working directory was `/home/agent/workspace`, not the clone. By the kit spec a hook sees `WORKSPACE_DIR` only when it lists the name under `env`. The proof listed it and did not try without. |
| Does a hook shipped by a kit run on commits in the clone? | Yes. With `core.hooksPath` set system-wide by the install hook, the kit's `pre-commit` ran on a commit, and refused one that staged the marked file. The same commit went through with `--no-verify`. |
| Are commits in the clone signed? | Yes, without `-S`. The sandbox listed one key, the first throwaway key. `git-identity@1` set a name and email inside (values not read); the proof's commits carried a made-up identity given on the command line. |
| What does `sbx` add to the host repository? | A remote named `sandbox-clone-proof` in `.git/config`, present only while the sandbox runs. Its URL is `/sandbox/clone-proof`. It fetches into `refs/remotes/sandbox-clone-proof/*` and also into `refs/sandboxes/clone-proof/*`. Its `uploadpack` setting runs `sbx upload-pack clone-proof` against the daemon's socket. Of what was checksummed (the working tree, the hooks other than Git's samples, and `.git/config`), nothing else changed at any step. |
| Does the owner's fetch work? | Yes. `git fetch sandbox-clone-proof`, from a shell with no SSH agent, brought the sandbox's branch and `main`. The host's branch, commit, working tree and hooks were unchanged. |
| Does the signature verify on the host? | Yes. `git verify-commit` on the fetched commit, with an allowed-signers file naming the first throwaway key: Good "git" signature. Against the second key: "No principal matched", exit 1. The commit made with `--no-verify` was signed like the others. |
| Does a kit edit in the sandbox reach the host? | Only as a diff. The sandbox committed changes to `kits/project/project.yaml` and `Makefile`. On the host both files stayed as they were, and the changes showed in `git diff main..sandbox-clone-proof/feat/clone-proof`. |
| Does a fetch re-point the sandbox's SSH agent? | No, in one run. A fetch from a shell whose `SSH_AUTH_SOCK` was the second throwaway agent left the sandbox on the first key. |
| Does the sandbox stay up? | Not with nothing attached, as far as seen. It was found stopped 43 seconds after `sbx create` returned, and the remote was not in the host's `.git/config` then. The first `sbx exec` started it, and the remote appeared. It stayed up across gaps of under 20 seconds between entries. The mount test saw the same once. An attached session was not tried, and the cause was not looked into. |
| What does `sbx stop` do to the host repository? | It removed the remote entry and the `refs/remotes/sandbox-clone-proof/*` refs, and printed that the remote "is restored when the sandbox next starts". `refs/sandboxes/clone-proof/*` stayed. A fetch then failed with "Could not read from remote repository" and did not start the sandbox. |
| What survives a stop and start? | The clone, with its branch and commits; the system-wide hook path; and the agent, still on the first key when entered with none. The remote entry came back when `sbx exec` started the sandbox. |
| What survives removal? | Fetched work only. `sbx rm --force` warned that commits in the clone "are lost on removal unless fetched first" and that fetched branches "are mirrored into refs/sandboxes/clone-proof/* and survive removal". Afterwards the fetched commits were still in the host repository under those refs, a commit that was never fetched was gone, the remote entry was gone, and the host's checksums matched the start. `sbx volume ls` showed no volume before or after. |

**What this changes**

- Clone mode works with the design as proposed: local mixins kept in the repository and passed by path. The signing mixin needs no change, and verification happens on the fetched ref.
- The commit hook can reach the clone by two routes. A kit can ship hooks in its image and set `core.hooksPath`; that ran here. Or an install hook can act on the clone, for example by running `make setup` there; the clone is in place when install hooks run, and no setup was run here. The first route makes Git ignore the clone's own `.git/hooks`, so the two do not combine as they stand.
- Neither route is enforcement. The agent is root in the sandbox, and `--no-verify` passed the kit's hook. A hook in the sandbox helps the agent catch problems early. The checks that hold are CI on the pushed branch and the owner's review of the fetched diff.
- The review has to happen on the diff, before the branch is checked out. Checking the agent's branch out on the host and running its `make` targets there runs the agent's code on the host, which is what clone mode was chosen to avoid. Docker's docs say to treat such changes like "a pull request from an untrusted contributor".
- Untracked files in the host folder are readable from the sandbox. A real `.env` in the project folder is exposed to the agent, and to whatever the network rules let it reach. Clone mode does not change that.
- The clone carries `origin`. What keeps the sandbox from pushing is that it has no GitHub credential and no key GitHub accepts for login, plus any network deny (decisions 12, 14 and 15).
- The agent starts from the last commit. Uncommitted host work is not in the clone, so the owner commits before creating the sandbox.
- Fetching needs a running sandbox, and a sandbox with nothing attached was found stopped within a minute. So "fetch later" means starting the sandbox first. A `make` target that starts the sandbox and fetches is a candidate; it is not designed.
- Removing a sandbox loses whatever was not fetched. Fetched branches stay in the host repository under `refs/sandboxes/<name>/*` until someone deletes those refs.
- The owner's fetch is not a way for their everyday SSH agent to reach the sandbox, in the one run tried. `sbx exec` and `sbx run` from an ordinary shell still are (see Signing proof), which is what the machine-wide setting is for.

**Not covered**

- A started agent (`sbx run`) and an interactive terminal, including whether `sbx` asks anything there.
- `codex` and `pi`.
- Root in the sandbox against the source mount.
- A real tool install in the clone, such as Aqua, `uv` and the skill scanner, and the hosts it needs. The setup proof covered it later.
- The machine-wide `ssh.agentSocketPath` setting.
- How later host commits reach an existing clone. `clone.originFromSource` is the documented setting; it was not tried.
- `sbx rm` without `--force`.
- Whether GitHub shows such a commit as verified.

## Setup proof (run 11 Dec 2026)

The owner chose the setup step and then asked for this proof ("Yes, run it"). It ran the current agent template's real `make setup` from a kit's install hook, in a clone-mode sandbox, and then made commits there so the template's real hook ran.

**Setup**

- `sbx` v0.56.0, `claude` at `latest` (`sha256:b5b49f12…`), `--clone --skills off`, stdin closed, no SSH agent passed. Sandboxes were made with `sbx create` and entered with `sbx exec` only. The agent was never attached or prompted, and nothing was run with `sudo`.
- Scratch project: a copy of `skills/agent-project-scaffold/assets/template`, rendered by hand: the two placeholders filled in and the scripts made executable. `init-agent-project` was not used, because it runs `npx` on the host. The five project skills were copied into `.claude/skills/` so the scanner had something to scan. The source project was only read.
- Kit: one project mixin kept in the repository, with no Dockerfile, shown below. Its first install hook, as root, downloads `aqua` v2.62.3, the version the template's CI pins, and checks it against a SHA-256 written in the kit. Its second, as uid 1000, goes to the clone and runs `make setup`. Both hooks write their output to a file and always exit 0, so that a failure could be read afterwards. The kit also has a runtime allow for `api.osv.dev`.
- The SHA-256 was taken from the checksum file of the same release as the download. That shows the mechanism; it is not an independent pin.
- Three creations in all. Run 1 as above. Run 2 after removing run 1, with one line added to the second hook: a full `aqua install` after `make setup`. The third used a kit whose only hook exits 7, with no workspace, to see what a failing hook does.
- The host was judged by checksums of the scratch project's working tree, hooks and `.git/config`.
- Also read: the names of the secrets stored with `sbx` on the host (`sbx secret ls`), and inside the sandbox the names of credential variables and the shape of one. No value was printed.
- Hosts come from `sbx policy log`. It is kept per sandbox name, so it spans runs 1 and 2. Which step used a host is judged from the times in it.
- Removed afterwards: every sandbox and image the proof made. No approval was answered. The owner's three sandboxes and the machine's settings were not touched. Logs are in `/private/tmp/claude-501/s/960466340037/scratchpad/setup-proof/logs/`, which is temporary.

The project mixin as used in run 2:

```yaml
# syntax=docker/sandbox-kit:3
schemaVersion: "3"
kind: mixin
displayName: Setup proof project kit
description: Throwaway kit that installs aqua and runs make setup in the clone at creation

capabilities:
  - type: com.docker.sandbox/network-policy@2
    config:
      runtime:
        allow:
          - api.osv.dev

  - type: com.docker.sandbox/lifecycle@1
    config:
      install:
        - command: |
            set -u
            {
              echo "start $(date -u +%FT%TZ) user=$(id -un) arch=$(uname -m)"
              case "$(uname -m)" in
                aarch64|arm64) f=aqua_linux_arm64.tar.gz; sum=a6b485fc465cd9317a2d8421bd145d4364606690fa49840347eca9ec84223fa9 ;;
                x86_64) f=aqua_linux_amd64.tar.gz; sum=89cb081adb19e425b1dca6b16d912c349a43535ce88d8713050738c9263618d0 ;;
                *) f=; sum= ;;
              esac
              if [ -z "$f" ]; then echo "unsupported architecture"; else
                d=$(mktemp -d)
                echo "fetch tool: $(command -v curl || command -v wget || echo none)"
                curl -fsSL --max-time 180 -o "$d/$f" "https://github.com/aquaproj/aqua/releases/download/v2.62.3/$f"; echo "download exit=$?"
                echo "$sum  $d/$f" | sha256sum -c - >/dev/null 2>&1; rc=$?; echo "checksum exit=$rc"
                if [ "$rc" -eq 0 ]; then tar -xzf "$d/$f" -C "$d" aqua && install -m 0755 "$d/aqua" /usr/local/bin/aqua; echo "install exit=$?"; fi
              fi
              echo "aqua: $(command -v aqua || echo missing) $(aqua --version 2>&1 | head -1)"
              echo "end $(date -u +%FT%TZ)"
            } > /var/tmp/setup-proof-aqua.txt 2>&1
            exit 0
          description: Install aqua v2.62.3 after checking its pinned SHA-256
        - command: |
            set -u
            {
              echo "start $(date -u +%FT%TZ)"
              echo "user=$(id -un) uid=$(id -u) HOME=${HOME:-<unset>} WORKSPACE_DIR=${WORKSPACE_DIR:-<unset>}"
              echo "PATH=$PATH"
              echo "environment names: $(env | cut -d= -f1 | sort | tr '\n' ' ')"
              echo "aqua=$(command -v aqua || echo none) make=$(command -v make || echo none) git=$(command -v git || echo none) uv=$(command -v uv || echo none)"
              if [ ! -w "${HOME:-/nonexistent}" ]; then echo "HOME is not writable for this user; using /home/agent"; export HOME=/home/agent; fi
              cd "$WORKSPACE_DIR" && echo "cwd=$(pwd) owner=$(stat -c %U .)" && make setup
              echo "make setup exit=$?"
              echo "full tool download start $(date -u +%FT%TZ)"
              AQUA_ROOT_DIR="$WORKSPACE_DIR/.tools/aqua" AQUA_ENFORCE_CHECKSUM=true AQUA_ENFORCE_REQUIRE_CHECKSUM=true aqua install
              echo "aqua install exit=$?"
              echo "end $(date -u +%FT%TZ)"
            } > /var/tmp/setup-proof-setup.txt 2>&1
            exit 0
          user: "1000"
          env: [WORKSPACE_DIR]
          description: Run make setup in the clone as the agent user, then download every pinned tool
```

**Results**

| Question | Result |
|---|---|
| Does `make setup` run from a kit's install hook, in the clone? | Yes, exit 0 in both runs. It installed pre-commit 4.6.2 and the skill scanner 2.0.13 and copied the launcher to `.git/hooks/pre-commit`. |
| Is the hook's `user:` honoured? | Yes. The second hook ran as `agent` (uid 1000) with `HOME=/home/agent`. Everything under `.tools` was owned by `agent`. The clone's `git status` stayed clean, since `.tools/` is ignored. |
| What environment does an install hook get? | `WORKSPACE_DIR`, which the kit declared, plus `PATH`, `HOME`, `USER`, `TERM`, `PWD` and the proxy and certificate variables, such as `HTTPS_PROXY`, `SSL_CERT_FILE` and `NODE_EXTRA_CA_CERTS`. It did not get `GH_TOKEN`. |
| How did `aqua` get in? | The first hook downloaded it with `curl`, which the image has. The checksum matched, and it went to `/usr/local/bin`. It took 2 seconds. |
| Does the image need `uv`? | No. The template's `aqua.yaml` pins `uv` 0.12.9, and the Makefile puts aqua's links first on `PATH`. The image has its own `uv` 0.13.13; that one was not used. |
| How long does creation take? | Run 1: 42 seconds, 31 of them setup. Run 2, with every tool downloaded: 58 seconds, 47 of them setup. The agent image was already cached both times. |
| How big is the result? | `.tools` was 637 MB in run 1 and 1001 MB in run 2. `.tools/uv-tools`, which holds the skill scanner and pre-commit, is 547 MB of that; how it splits between the two was not measured. `.tools/aqua` was 91 MB in run 1. `uv`'s managed Python sits outside `.tools`, under the agent's home. |
| Does `make setup` download the tools? | Not all of them. Its `aqua install -l` only makes links, and a tool is downloaded the first time it runs. After run 1's setup, only `uv`, which setup itself uses, and `gh`, which aqua uses for verification, had been downloaded. |
| Does the template's real hook run on a commit in the clone? | Yes. pre-commit ran both entries: `make project-precommit` and the skill scanner. |
| Run 1: does it pass? | **No.** The commit was refused after 32 seconds. The hook's first use of `actionlint` made aqua download it and check its GitHub attestation, and GitHub's API answered "HTTP 401: Bad credentials" on every try. The skill scanner entry passed. |
| Why the 401? | A sandbox session has `GH_TOKEN` set to a placeholder. Its value was never printed; only its shape was tested: it has a GitHub token prefix and contains a placeholder word. `sbx secret ls` on the host shows `anthropic` and `openai` only, so there is no `github` secret for the proxy to put in its place. GitHub rejected what arrived. The install hook has no `GH_TOKEN`, and there the same check passed for `uv`. With `GH_TOKEN` taken out of the environment, the same download and check passed, and a second commit passed in 10 seconds. |
| Run 2: does the hook pass when everything is downloaded at creation? | **Yes.** All tools were present when the sandbox came up. A commit in the session's own environment, placeholder token included, passed in 6 seconds and downloaded nothing. The network log shows no request from the sandbox during it. |
| Which hosts did setup and the hook use? | `github.com`, `release-assets.githubusercontent.com`, `raw.githubusercontent.com`, `api.github.com`, `tuf-repo.github.com`, `tuf-repo-cdn.sigstore.dev`, `tmaproduction.blob.core.windows.net`, `pypi.org`, `files.pythonhosted.org`, and in run 2 `nodejs.org`. The machine's default policy allows all ten. `tmaproduction.blob.core.windows.net` was contacted at the times of aqua's attestation checks; which tool calls it was not traced. The same log holds traffic that is not the setup step's: `api.anthropic.com`, and `deb.debian.org:80` and `dhi.io:80`, both contacted after the second hook had ended. |
| Does a tool call out when it only starts? | Once, it seems. `raw.githubusercontent.com` was contacted while the proof was only asking `pre-commit` and `skill-scanner` for their versions, in both runs. Which of the two made the request was not traced. |
| Was anything blocked? | `releases.astral.sh:443`, in both runs. Both times fell inside the second hook, just after `uv` was downloaded and as it fetched its managed Python, so `uv` is the likely caller. Python 3.12.14 was downloaded all the same; from where was not traced. It left a pending approval, as the sandbox's gateway did. Neither was answered, and both were gone after removal. |
| Was `api.osv.dev` used? | No. The template has no lockfile yet, so `dependency-audit` skipped. The machine's default policy denies that host. The kit's allow for it was not exercised. |
| Does a failing install hook stop creation? | Yes. `sbx create` printed the hook's output and "error: failed to apply kit to sandbox", and exited 1. No sandbox was left. It also printed a `docker run` line for reproducing the hook. |
| Did the host change? | No. After removal the checksums matched the start, and no `.tools/` appeared on the host. While a sandbox ran, only the remote entry in `.git/config` differed. |

**What this changes**

- The setup step works as the owner chose it: one install hook that runs `make setup` in the clone as the agent user. It needs `aqua` in the sandbox first, and nothing else. `uv` comes from `aqua.yaml`.
- `make setup` as it stands is not enough in a sandbox. It leaves most tools to be downloaded on first use, which is the agent's first commit, and there the download fails aqua's attestation check because of the placeholder `GH_TOKEN`. What ran and worked: downloading every tool during setup, with `aqua install` and no `-l`.
- That covers only the tools pinned when the sandbox is created. A tool added or bumped in `aqua.yaml` during a session is downloaded on first use. It would meet the same 401 if aqua checks a GitHub attestation for it, as it does for `uv` and `actionlint`. `shellcheck` was downloaded during the refused commit without trouble.
- Where that full download lives had two answers. It can go in `make setup` itself, which keeps one command for host, CI and sandbox but makes CI download tools a job does not use. Or the kit's hook runs it after `make setup`, which keeps the template's setup as it is but adds a second line only the sandbox has. The owner chose `make setup` itself (decided item 16).
- Downloading at creation is also what the network design wants. The sandbox then needs none of the download hosts at runtime. Under deny-all, the install phase needs the ten hosts in the table. At runtime, the passing commit in run 2 contacted no host. Expected and not run: `api.osv.dev` once the project has a lockfile. A runtime list may also need `raw.githubusercontent.com`, which a tool called when asked for its version.
- It touches decision 15. That decision's suggested deny for `api.github.com` must not cover the install phase, because aqua's attestation check needs that host during setup. Whether a kit can deny a host at runtime and allow it during install was not run.
- Sessions carry a placeholder `GH_TOKEN` although no kit here declares a GitHub credential. With no `github` secret stored with `sbx`, GitHub rejects it. Documented, not run: Docker's docs list `github` as a built-in service whose stored secret the proxy injects into requests to `github.com` and `api.github.com`, and say the agent can then create pull requests. A global `github` secret would then undo "the owner pushes" (decided item 13) for every sandbox. Suggested: the README says not to store one.
- Each sandbox costs about a minute and about 1 GB with today's tool set. More than half the size is the Python environments of the skill scanner and pre-commit; the scanner pulls in many more packages than pre-commit's eleven. Decisions 6 and 7 set this.
- `releases.astral.sh` leaves a pending approval at every creation unless the kit allows it during install, or `uv` is told to skip it.
- A failing setup stops creation and shows the hook's output. So the real kit's hook should fail when setup fails, unlike the proof's, which always exited 0 to keep its log.
- The proof's way of getting `aqua` works, but it puts aqua's version and checksum in the kit as well as in CI, so there are two places to bump. Not designed. A kit image with `aqua` in it was not tried here. The owner later asked whether the whole tool download could move into an image. That was then run, and it did not need the builder sandbox (Image-build proof).

**Not covered**

- Deny-all. Every host used is in the machine's default policy, so the run says nothing about whether a kit's allow list is complete. No install-phase rule was declared.
- `codex` and `pi`, and an x86 machine.
- A started agent, and what an agent does when the hook refuses its commit.
- The Go template, which sets a repo-local `core.hooksPath`.
- A project with a lockfile, so `dependency-audit` and `api.osv.dev` were not exercised.
- `make check` in the sandbox. Only the commit hook was run.
- Whether `.tools` and the hook survive a stop and start. The clone-mode proof saw the clone survive one. On the image route they did (Image-build proof).
- `init-agent-project` and Copier. The project was rendered by hand.

## Image or creation-time setup (asked 11 Dec 2026; docs only, later proven)

The owner asked, while the push design was being worked on: "Do we have to do it and sandbox creation, or can we just build it into a dockerfile that the sandbox uses, so that the result is cached on image build?" It was a question, not a decision. After the proof in the next section the owner chose the image (decided item 18). The answer in this section comes from Docker's pages saved on 10 Dec, the kit spec and the `sbx` 0.56.0 help; nothing was run for it. The owner then asked for a proof, and the next section holds what ran. Where the two differ the proof is right, and the differences are marked here.

**Short answer**

- No, the tool download does not have to happen at creation. A kit can carry a Dockerfile, and Docker's authoring page says to install tools during the image build so that every sandbox reuses them. Its table puts Dockerfile steps at image build, install hooks once at creation, and startup hooks at every start.
- One part has to stay at creation: the commit hook goes into the clone's `.git/hooks`, and the clone exists only once the sandbox is created.

**Which Dockerfile**

- The project kit's own (recommended). By Docker's tool-mixin page, a mixin's Dockerfile builds in one stage and copies the result into an empty final stage, the mixin carries only the files its Dockerfile adds or changes, and `sbx` lays them over the agent's filesystem. One Dockerfile then serves `claude`, `codex` and `pi`.
- A custom template image passed with `-t`. That replaces the agent's image, so it means one image for each agent, built and pinned outside the kits. The owner's machine already holds one custom template image, so they may have meant this; not asked.
- A saved snapshot (`sbx template save`). Not a build: it captures one sandbox after someone set it up. Set aside.

**What the move changes (from the docs; reasoning where marked)**

1. Where the downloads happen. Docker's tool-mixin page says a download in the Dockerfile uses the builder's network and needs no rule in the kit. By the CLI's help, a kit built from a local directory builds in a shared sandbox named `sbx-kit-builder`, whose image store is the build cache. Which network rules govern that builder was not found in the pages read. A proof has to answer this first, because it decides whether the move tightens the supply-chain story or only moves the downloads out of sight. The proof's answer: on the owner's machine the build runs in Docker Desktop on the host, which `sbx` neither filters nor logs. The builder sandbox is used only when no `docker` command is found, and it allows every host.
2. What the project sandbox still needs. Reasoning: with the pinned tools in the image, the sandbox needs none of the ten download hosts from the setup proof for them, at install or at runtime. That would remove the reason `api.github.com` must stay open during install (decision 15), and it would help the push design keep the token off that host. It holds only if setup at creation downloads nothing (see Recommended). The placeholder-`GH_TOKEN` failure could then only meet a tool whose pin changed after the image was built.
3. The pin files. By the kit spec, the descriptor's directory is the root of the build context and a Dockerfile path must not leave it. `aqua.yaml` and its checksum file sit at the repository root, where CI reads them. Either they move into the kit's directory and the `Makefile` and CI point there, or the kit carries a copy, which is the second tool list the design rules out. Not designed.
4. Where the tools live. An image cannot put files into a clone that does not exist yet. So the tools sit at a fixed path outside the workspace, and `make setup` has to look there in a sandbox and in `.tools/` on the host and in CI. Expected and not checked: `uv`'s tool environments record absolute paths, so they must be built at the path they run from.
5. Staleness. A sandbox keeps the kits it was created with (Kit proof). A tool bumped later is not in that sandbox's image.
6. The builder. `sbx-kit-builder` does not exist on the owner's machine. The proofs' kits only copied files and no builder appeared; a Dockerfile that runs commands is expected to create it. It is shared by all kit builds and stays until `sbx kit builder rm`, and the `sbx kit` commands are marked experimental. The proof showed this expectation wrong: a Dockerfile that runs commands also built in Docker Desktop, and no build needed the builder.
7. Time and size. In the setup proof creation took 58 seconds, 47 of them in setup, and `.tools` was 1 GB in each sandbox. An image pays that once for each change to the pins. What a creation costs afterwards was not measured.

**Recommended at the time (previous agent; the owner has since chosen the image, decided item 18)**

- Put the tool download in the project kit's Dockerfile, and keep `make setup` in the kit's install hook. In a sandbox it then finds every tool in place and only installs the commit hook. `make setup` stays the one command for host, CI and sandbox.
- (Refused by the owner on 11 Dec, decided item 19.) Keep the download hosts closed to the project sandbox. A tool the image lacks then makes setup fail at creation, and the fix is a rebuilt image, not a quiet download. The other choice is to leave those hosts open during install so that setup can fetch what is missing. That keeps creation working with a stale image and gives up the closed hosts; the two cannot both hold. With the pin files in the kit's directory, a changed pin is expected to rebuild the image at the next creation.
- This is the usual split. Docker's table says so, and dev containers divide the same way: an image for tools and a post-create command for the workspace (see decision 13).
- Only after a proof on a throwaway sandbox shows these: what governs the builder's network; that the pin files can serve both the repository and the build without a second list; that tools built in the image run under `claude` from the fixed path; that `make setup` contacts no host when every tool is in place, and fails clearly when one is missing; that a changed pin rebuilds the image at the next creation; and the creation time and disk use afterwards. If any of these fails, keep decided item 16 as it is. The proof ran and showed each of them on `claude`. The builder's network is the one answer that counts against the move (Image-build proof).
- Asked "Do you want me to run an image-build proof next?", the owner answered "Yes, run it".

## Image-build proof (run 11 Dec 2026)

The owner asked for this proof ("Yes, run it") after the docs-only answer above. It moved the tool download into the project kit's image, left `make setup` in the kit's install hook, and created clone-mode sandboxes with the download hosts denied. The proof changed no decision. After it the owner chose the image (decided item 18).

**Setup**

- `sbx` v0.56.0 and Docker Desktop (engine 29.10.1) on the owner's Mac, arm64. `claude` at `latest` (`sha256:b5b49f12…`; Debian 13, glibc 2.41), `--clone --skills off`, stdin closed, no SSH agent passed. Sandboxes were made with `sbx create` and entered with `sbx exec` only. The agent was never attached or prompted, and nothing was run with `sudo`.
- Two small probe kits came first. Each has a build step that records the build's environment names and tries four requests, among them two hosts the machine's policy denies to sandboxes, `example.com` and `api.osv.dev`. The first was built from an ordinary shell. The second was built with `docker` taken off `PATH` for that one command.
- Scratch project: the agent template rendered by hand as in the setup proof, then one commit that applies the image route (below). The source project was only read.
- Four creations, each under a new name, each with `--deny-network` for the ten hosts the setup proof's downloads used. Run A was the first build. Run B followed a commit outside the kit's folder, run C a change to the kit's descriptor only, and run D a comment added to `aqua.yaml`.
- Removed afterwards: every sandbox, image and volume the proof made; the builder sandbox, which appeared during the proof; and the proof's own records in Docker Desktop's build cache (24 records, 5.8 GB). The 16 older records there, 26 MB from the earlier proofs' kits, were left. `sbx`'s listings then matched the start. No approval was answered. The owner's three sandboxes, `wie-sandbox` and the machine's settings were not touched. Logs are in `/private/tmp/claude-501/s/960466340037/scratchpad/image-proof/logs/`, which is temporary.

**What the image route changed in the template** (one commit, nine files)

- `aqua.yaml` and `aqua-checksums.json` moved into `kits/project/`, because a kit's build can read only its own folder. The `Makefile` exports `AQUA_CONFIG` to point there.
- New `kits/project/install-tools`. Given a folder, it downloads every pinned tool into it: `aqua install`, then pre-commit and the skill scanner with `uv`. It keeps `uv`'s Python inside that folder (`UV_PYTHON_INSTALL_DIR`, the name `uv`'s help gives) and holds the two Python tool versions. `make setup` runs it with `.tools`; the Dockerfile runs it with `/opt/project-tools`.
- `scripts/install-pre-commit` keeps only its hook half, and `scripts/install-skill-scanner` is gone. Their download halves are the new script.
- `.gitignore`: `.tools/` became `.tools`. In a sandbox `.tools` is a link, and the old pattern matches directories only.
- The kit gained a Dockerfile, and its one install hook links `.tools` in the clone to `/opt/project-tools` and then runs `make setup` as the agent user.

The Dockerfile, `kits/project/project.dockerfile`:

```dockerfile
FROM buildpack-deps:trixie-curl AS build
ARG TARGETARCH
ARG AQUA_VERSION=v2.62.3
ARG AQUA_SHA256_ARM64=a6b485fc465cd9317a2d8421bd145d4364606690fa49840347eca9ec84223fa9
ARG AQUA_SHA256_AMD64=89cb081adb19e425b1dca6b16d912c349a43535ce88d8713050738c9263618d0

RUN set -eu; \
    case "$TARGETARCH" in \
      arm64) sum=$AQUA_SHA256_ARM64 ;; \
      amd64) sum=$AQUA_SHA256_AMD64 ;; \
      *) echo "unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    f=aqua_linux_$TARGETARCH.tar.gz; \
    curl -fsSL --max-time 180 -o "/tmp/$f" "https://github.com/aquaproj/aqua/releases/download/$AQUA_VERSION/$f"; \
    echo "$sum  /tmp/$f" | sha256sum -c -; \
    tar -xzf "/tmp/$f" -C /usr/local/bin aqua; \
    aqua --version

COPY aqua.yaml aqua-checksums.json install-tools /src/kit/

RUN /src/kit/install-tools /opt/project-tools

FROM scratch
COPY --from=build /usr/local/bin/aqua /usr/local/bin/aqua
COPY --from=build --chown=1000:1000 /opt/project-tools /opt/project-tools
```

The proof's copy also wrote a short build record into the image. The install hook's command, without the lines that only record what happened:

```sh
cd "$WORKSPACE_DIR" && ln -s /opt/project-tools .tools && make setup
```

The proof's download script, `kits/project/install-tools`, in full. `make setup` runs it with `.tools`, and the image build runs it with `/opt/project-tools`. It still installs the pre-commit package, which decided item 20 removes; the skill scanner block stays.

```sh
#!/bin/sh
# install-tools TOOLS_ROOT
# Download every pinned tool into TOOLS_ROOT. The one list of tool pins is this folder:
# aqua.yaml and its checksum file for the aqua tools, and the two versions below for the Python tools.
# `make setup` runs it with .tools; the kit's image build runs it with /opt/project-tools.
set -eu

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
[ $# -eq 1 ] || { printf 'usage: install-tools TOOLS_ROOT\n' >&2; exit 2; }
mkdir -p "$1"
root=$(CDPATH='' cd -- "$1" && pwd)

pre_commit_version=4.6.2
skill_scanner_version=2.0.13

command -v aqua >/dev/null 2>&1 || { printf 'install-tools: aqua is required\n' >&2; exit 1; }

AQUA_CONFIG=$here/aqua.yaml
AQUA_ROOT_DIR=$root/aqua
AQUA_ENFORCE_CHECKSUM=true
AQUA_ENFORCE_REQUIRE_CHECKSUM=true
export AQUA_CONFIG AQUA_ROOT_DIR AQUA_ENFORCE_CHECKSUM AQUA_ENFORCE_REQUIRE_CHECKSUM
aqua install
PATH=$AQUA_ROOT_DIR/bin:$PATH
export PATH

UV_TOOL_DIR=$root/uv-tools
UV_TOOL_BIN_DIR=$root/bin
UV_PYTHON_INSTALL_DIR=$root/uv-python
export UV_TOOL_DIR UV_TOOL_BIN_DIR UV_PYTHON_INSTALL_DIR

# have NAME VERSION-LINE: true when TOOLS_ROOT/bin/NAME is there and reports that version.
have() {
  [ -x "$root/bin/$1" ] &&
    LITELLM_LOCAL_MODEL_COST_MAP=True ORT_DISABLE_TELEMETRY=1 "$root/bin/$1" --version 2>/dev/null | grep -Fq "$2"
}

if have pre-commit "pre-commit $pre_commit_version"; then
  printf 'pre-commit %s is already installed.\n' "$pre_commit_version"
else
  uv tool install "pre-commit==$pre_commit_version" \
    --python 3.12 --managed-python --no-progress --exclude-newer '7 days'
fi

if have skill-scanner "skill-scanner $skill_scanner_version"; then
  printf 'Cisco AI Skill Scanner %s is already installed.\n' "$skill_scanner_version"
else
  uv tool install "cisco-ai-skill-scanner==$skill_scanner_version" \
    --python 3.12 --managed-python --no-progress --exclude-newer '7 days'
fi
```

**Results**

| Question | Result |
|---|---|
| Where is a local kit's image built? | In Docker Desktop on the host, when a `docker` command is on `PATH`. `docker buildx history ls` lists the builds, the earlier proofs' kits among them. That also holds for a Dockerfile that runs commands. With `docker` off `PATH`, `sbx` printed "building in builder sandbox sbx-kit-builder…" and built there. How `sbx` chooses was not found in the pages read. `sbx kit validate` runs the build as well. |
| What network does the Docker Desktop build have? | Not `sbx`'s. The build had no proxy variables, GitHub's certificate was the public one, and both denied hosts answered. Nothing from it appears in `sbx policy log`. |
| And the builder sandbox? | Its own kit allows every host: `sbx policy ls sbx-kit-builder` reads "allow all hosts". Its log shows the probe's requests to both denied hosts as allowed; that build's own record was not read. Its traffic is logged under its name. |
| Did a build create the builder? | No. It appeared after `sbx kit builder history ls` was run to look for build records, with an empty history; that command is the likely cause. `sbx kit builder rm --force` removed it but left its volume listed under `sbx volume ls`, although the status text says removal reclaims the cache. `sbx volume rm` removed the volume and freed 777 MB. |
| Are files beside the descriptor in the build? | Yes. `COPY` reached the pin files and the script. Only the final stage's files reached the sandbox. |
| Does the image build work? | Yes. 85 seconds on run A by `sbx`'s count, 34 of them the tool download. Result: 1,092 MB under `/opt/project-tools`, owned by `agent`: aqua 455, the `uv` tools 506, Python 87. |
| Did the integrity checks run in the build? | Yes. The build's log (`docker buildx history logs`) shows aqua verifying GitHub's attestations for `uv` and actionlint and an SLSA check for osv-scanner, which passed, with checksum enforcement set by the script. |
| Do the tools run under `claude` from the fixed path? | Yes, all of them: pre-commit 4.6.2, skill scanner 2.0.13, `uv` 0.12.9, node 24.20.0, actionlint 1.7.12, shellcheck 0.11.0, gitleaks 8.30.1 and osv-scanner 2.5.1. pre-commit's Python resolves inside `/opt/project-tools`. The build stage was Debian 13, as the agent image is. |
| Does `make setup` at creation work, and what does it cost? | Yes: exit 0 in all four runs, in 6 to 7 seconds. It found every tool in place and installed the hook. `git status` in the clone stayed clean. Run again in a session, it took 2 seconds. |
| Does setup contact a host? | No. With the ten hosts denied, the sandbox's log after creation, after a look inside and after the commit held only the agent kit's own traffic (`api.anthropic.com`, `deb.debian.org:80`, `dhi.io:80`). Nothing was blocked but the gateway name seen in every proof. `releases.astral.sh` was not asked for. |
| Does the template's real hook pass on a commit? | Yes. Both entries passed in 6 seconds, with no request. |
| How long does creation take? | Run A, with the first build: 127 seconds. Run B, image cached: **14 seconds**, against 58 in the setup proof. Run C: 26 seconds. Run D: 115 seconds. |
| What rebuilds the image? | A commit outside the kit's folder: nothing, and `sbx` reported the kit "cached". A change to the descriptor only: a 9-second rebuild that reused the tool layer. A comment added to `aqua.yaml`: the full download again, 76 seconds. |
| What happens when a tool is missing and the hosts are denied? | Setup fails at once and says why. Pointed at an empty tools folder, the script exited 1 with aqua's error naming its request to `api.github.com` and "403". With one pin changed inside the clone, `make setup` failed the same way. |
| Do the denies hold? | Yes. In a session, requests to `api.github.com`, `github.com` and `pypi.org` got HTTP 403, and an allowed host answered. During the install hook, in runs C and D, `api.github.com` got 403. `sbx policy ls <name>` read "deny 10 hosts". The refused requests were logged as blocked and left no pending approval, and the rules were gone after `sbx rm`. |
| Do the link, the hook and the tools survive a stop and start? | Yes, on run A, along with the branch and its commit. |
| How much disk? | A sandbox on the cached image: host free space fell by 31 MB (run B). Each full build: about 6 GB, of which 2.6 GB was Docker Desktop's build cache and about 1.4 GB the kit image in `sbx`'s store; the rest was not traced. Removing a sandbox clears neither. After all removals free space was still about 5.7 GB below the start; where it went was not traced. |
| Does a mixin image's `ENV` reach the sandbox? | It reached an `sbx exec` session and not the install hooks. From the probe. |
| Did the host change? | No. The scratch repository's checksums matched after removal, and no `.tools` appeared on the host. |

**What this changes**

- The owner's idea works on `claude`: tools in the project kit's image, `make setup` at creation. One Dockerfile is expected to serve the other two agents; not run.
- The gain is larger than the docs-only answer said. A sandbox comes up in 14 seconds, not 58, and nothing is downloaded for it. Each sandbox still holds the 1,092 MB of tools, but they come from the shared image: the host's free space fell by 31 MB for a new sandbox. What the setup proof's 1 GB per sandbox cost the host was not measured, so the two figures are not a like-for-like saving. The project sandbox needs none of the download hosts, at install or at runtime. `api.github.com` can stay denied from creation, which is what the push design wants. The placeholder-`GH_TOKEN` failure from the setup proof cannot occur while the pins match the image.
- The cost is where the downloads happen. In the setup proof they went through `sbx`'s proxy, which limits them to allowed hosts and logs them. On the image route they happen in Docker Desktop's build, which `sbx` neither filters nor logs, or in the builder sandbox, which allows every host. So the network policy no longer says anything about where tools come from. What still guards them: the pinned versions and checksums, aqua's attestation checks, `uv`'s seven-day rule, and a build that holds no credential, workspace or SSH agent. The README has to say this plainly.
- With the download hosts denied, as they were here on the `sbx create` line, a pin changed in a running sandbox makes `make setup` fail with a network error. The owner decided against those denies (decided item 19). Under the machine's default policy the hosts are open, so a changed pin is expected to download the new tool, as in the setup proof; not run here.
- Disk moves from the sandboxes to the host. Each change to a pin file leaves a new tool image and new build cache, several gigabytes, until someone removes them. Not designed: a `make` target or README step for that.
- The template changes above are the price. The pin files and the download script live in the kit's folder so that the build can read them, and the two Python tool versions moved from two scripts into that one script. That keeps one list. CI was not changed: it still calls `scripts/install-skill-scanner` and runs aqua from the repository root.
- For the real kit: pin the build stage's base image by digest. The proof used the tag `buildpack-deps:trixie-curl`; `docker buildx history inspect` shows the digest a build used and attaches provenance. Also set the owner of the copied `aqua` binary, which kept uid 1001 from the release archive.
- The denies sat on the `sbx create` line for the proof only. The design has none: the owner decided against them (decided item 19).
- `sbx kit validate` builds the kit. A validation step in CI or in the commit hook would therefore download the tools.

**Not covered**

- `codex` and `pi`, an x86 machine, and a started agent.
- The tool image built in the builder sandbox; only the small probe was built there. A machine without Docker Desktop, or with it stopped.
- The new download script on the Mac and in CI. It ran in the image build and in the sandbox only.
- A real pin bump with new checksums. Run D changed a comment, and the bump inside the sandbox was only there to see setup fail.
- Tools run outside `make` from the repository root. aqua looks for its config upward from the current directory, and the config is now in `kits/project/`. The `Makefile` sets `AQUA_CONFIG`, which covers `make` targets and the commit hook; a tool started by hand does not get it.
- Deny-all as the machine's policy, the Go template, a project with a lockfile, and `make check`.
- Tools owned by root. The image's tools are owned by `agent`, as `.tools` is today.

**Not tried (other ways to do the same)**

- The kit's descriptor at the repository root, so that the build reads `aqua.yaml` and `scripts/` where they are. It would break the `kits/` layout and make the whole repository the build context.
- Links at the repository root that point to the pin files in the kit's folder, in place of `AQUA_CONFIG`.
- An environment variable for the tools path in place of the `.tools` link. The probe showed that a mixin's `ENV` reaches sessions and not install hooks.

## Push research (docs read 11 Dec 2026, nothing run)

**Parked on 12 Dec (decided item 20):** push is deferred. Kept as the record for when it is taken up again.

The owner wrote, after the setup proof: "I'm feeling more and more like we should let the agent push, but only if we can severely limit what the token pushed into the container can do with absolute least privilege." Docs were read in answer. No sandbox was created, no token or secret was made or stored, and nothing on GitHub was touched. Each line says where it comes from: Docker's docs saved on 10 Dec, the `sbx` 0.56.0 help, or GitHub's docs read through two fetch helpers on 11 Dec. "Helper's inference" marks a point the docs do not state.

**What `sbx` does with a GitHub token (Docker's docs and `sbx secret set --help`)**

- The token does not enter the sandbox. A stored secret stays on the host; the sandbox gets a placeholder, and the proxy puts the real value into outbound requests to the service's domains.
- A secret can be stored for one sandbox: "Service secrets apply globally by default. Use --sandbox to scope a secret to one sandbox."
- The stored thing can be a command instead of a value (`--command`). The daemon runs it on the host and caches the result for 55 minutes by default; `--refresh on-demand` runs it at every use.
- `github` is a built-in service. Its domains are `api.github.com`, `github.com`, `raw.githubusercontent.com`, `gist.github.com`, `copilot.github.com` and `api.githubcopilot.com`. Sessions already carry its placeholder `GH_TOKEN` (see Setup proof).
- Approved domains per service are kept in `~/.config/sbx/credentials.yaml`, which can be written by hand. The file does not exist on the owner's machine. Docker's kits need no approval, so whether an entry there can narrow the built-in `github` service to `github.com` is not known.
- A conflict that decides how narrow the `sbx` side can be. The kit spec's own example presents a token to Git as `{domain: github.com, scheme: basic, username: x-access-token}`. Docker's credentials page says "`sbx` doesn't use `apiKey.inject[].scheme` in v3 kits" and asks for a header and a format. So a kit of ours that sends the token to `github.com` only, for Git and nothing else, may not be buildable in 0.56. The documented route is the built-in `github` service, which also sends the token to `api.github.com`.
- Run on this machine: nothing about injection. The setup proof saw only an unreplaced placeholder, and the policy log listed `api.github.com` as `forward-bypass`.

**Credentials GitHub offers for a push (GitHub's docs)**

| | Fine-grained personal token | GitHub App installation token | Deploy key |
|---|---|---|---|
| Who it is on GitHub | The owner. A token has its owner's abilities, cut down by its permissions | The app, a separate actor. Success "only depends on the app's permissions" | The key; Actions shows the admin who added it as the pusher |
| Narrowest scope | One repository, Contents write | One repository, Contents write; a token can be narrowed again when it is made | One repository, write, over SSH only |
| Lifetime | 1 to 366 days, or none | One hour | None |
| Can a ruleset fence it apart from the owner? | No: it is the owner. That an admin's token carries the admin's bypass is the helper's inference | Yes, by the rules' wording: apps can be on a bypass list, and the restrict rules let only bypass actors act. Helper's inference that an app left off the list is bound | A bypass actor since April 2024, for all deploy keys at once |
| Setup | Make the token; store it | Register an app, install it on the repository, keep its private key on the host, and run something that makes tokens | Add the public key to the repository |

- Contents write is wider than push. Through the API it can also merge a pull request, create and delete branches and tags, create releases, send `repository_dispatch`, and create bypasses for secret-scanning push protection.
- Workflow files need a separate Workflows permission. GitHub's page says to request it if the app needs to "access or edit" files in `.github/workflows`. That a push changing those files is refused without it is not stated on the pages read.
- Neither token can be limited to branches. The docs name only owner, repositories and permissions.
- Rulesets: "Restrict creations", "Restrict updates" and "Restrict deletions" each let only bypass actors act on matching branches or tags. Targets include and exclude patterns; `*` does not cross `/`, so a prefix needs `agent/**/*`, and perhaps `agent/*` as well. Whether merging a pull request counts as an update is not stated. A later read on 11 Dec added three points: the bypass list can hold repository roles, GitHub Apps and Dependabot; a ruleset targets one of branches, tags or pushes, so tags need their own; and no page read says whether the restrict rules bind a GitHub App or the Actions token.
- Plans: by the first helper's reading, rulesets and branch protection cover public repositories on Free and need Pro for private ones. The second read of the page found no plan box, and a third read, of three ruleset pages, found no plan named for a personal account's repositories. So this is reported once and not confirmed. File-path rules belong to push rulesets, which the pages describe for private and internal repositories only.
- An installation token is no longer 40 characters. Two sources read on 11 Dec give different dates. GitHub's changelog post of 2 October 2026 was read as putting tokens at about 520 characters, and warns of "Proxies, gateways, or middleware that truncate or reject long Authorization headers". GitHub's page on generating an installation token gives 27 April 2026 as the start of a new format, shown as `ghs_APPID_JWT`, and no length. The two fit if April was the start and October the end of the rollout; that reading is the previous agent's. Whether `sbx`'s proxy carries such a token was not run.
- Making an installation token outside Actions: GitHub documents the steps, a signed JWT and one API call, with sample scripts. Read again on 11 Dec: the JWT is signed with RS256, dated 60 seconds in the past, valid for ten minutes at most, with the app's client ID as issuer; the Bash example needs only `openssl`; the token request can name `repositories` and `permissions` to narrow the token; and the app's installation on a repository can be looked up with the same JWT. No `gh` command for it was found. Candidates only, none chosen: [Link-/gh-token](https://github.com/Link-/gh-token), a `gh` extension, 428 stars, last release March 2026, no narrowing flags in its README; [nabeken/go-github-apps](https://github.com/nabeken/go-github-apps); [advanced-security/github-app-auth](https://github.com/advanced-security/github-app-auth).

**What the app buys, and what it does not**

- The one-hour lifetime matters little here, because the token stays outside the sandbox either way. The long-lived secret is the app's private key, which stays on the host.
- The gain is identity. A personal token is the owner on GitHub, so no rule can treat the agent's pushes differently from the owner's. An app is its own actor: a ruleset can restrict every branch except one prefix, with the owner on the bypass list and the app off it. GitHub then refuses the agent's push to `main` or to anyone else's branch, whatever the sandbox does. Tags need the same rules in a second ruleset that targets tags. That is the previous agent's composition of documented rules, not a documented recipe, and it was not run.
- With that fence, the wide reach of Contents write shrinks to branches under the prefix. Left over by the wording of the rules: releases on existing tags, `repository_dispatch` and push-protection bypasses, all through the API. Keeping the token off `api.github.com` would close those, and that is the part in doubt on the `sbx` side.

**What no token limits**

- When review happens. With fetch-only the owner sees the diff before anything leaves the machine. With push the branch is on GitHub first, and public at once if the repository is public. A secret or a bad change is out before review. This is the real trade against fetch-only.
- What a push starts. A push runs workflows on that branch, and GitHub's guidance says anyone with write access can read all repository secrets. The current agent template is safe as it stands: `ci.yml` runs on pull requests and on pushes to `main` only, with `contents: read`, no secrets and `persist-credentials: false`. So an agent's branch push starts nothing, and a pull request runs with a read-only token. The template has to keep that, and the withheld Workflows permission is what stops the agent changing it.
- The hook in the sandbox is still not enforcement, and a pushed branch has not been reviewed.

**What push would ease**

- The gaps in decision 13: commits lost when a sandbox is removed before the owner fetches, and the remote that goes away when the sandbox stops. A pushed branch is on GitHub regardless.

**Recommended on 11 Dec, before the owner chose**

- The owner then chose this route: the app, as an optional kit, proof first (decided item 17). Push design carries it forward.
- A GitHub App with Contents write and nothing else, installed on the one repository. Its token is made on the host by a stored command and scoped to the one sandbox (`sbx secret set github --sandbox <name> --command …`).
- On GitHub, a ruleset fence: the app may create and update only branches under one prefix, and no tags. `main` keeps its pull request and signed-commit rules.
- The template keeps CI as it is: nothing runs on a branch push, and nothing that runs on a pull request holds a secret.
- An optional push kit, off by default, built only after a proof on a throwaway repository.
- A fine-grained token is the simpler route and the weaker one: one step to make, but it is the owner on GitHub, lasts up to a year, and cannot be fenced apart from the owner.
- A deploy key is set aside. It would need the forwarded SSH agent to log in to GitHub, which the signing-only key and the planned deny for `ssh.github.com` exist to prevent (decided items 12 and 13, decision 14). It also never expires.

**What a proof would have to show, and who does what (first list; Push design splits it into two stages)**

- Owner's steps, which an agent must not take: a throwaway repository, the app and its installation, the private key, the ruleset, and `sbx secret set`.
- Then, from a throwaway clone-mode sandbox: a push to a branch under the prefix succeeds; a push to `main`, to another branch and to a tag is refused; a push that changes a workflow file is refused; the long token survives the proxy; setup and a later tool download still pass when the proxy puts a real token on aqua's calls to `api.github.com`; what the token can do on `api.github.com`; a second sandbox does not get the secret; and whether the secret is gone after `sbx rm`.

## Push design (11 Dec 2026, after "Yes, App route"; nothing run on GitHub or in a sandbox)

**Parked on 12 Dec (decided item 20):** push is deferred. The owner's setup steps below are not pending, and the proof is not to be run. The draft token helper stays where it is, unused.

The owner chose the route (decided item 17). What follows was worked out afterwards from more docs, read through two fetch helpers, and from the `sbx` 0.56.0 help. No sandbox was created, no secret was stored, no app, repository or ruleset was made, and nothing was sent to GitHub. The shape, the fence and the helper are the previous agent's design; only the route is the owner's.

**Shape**

| Where | What | Who sets it up |
|---|---|---|
| GitHub | A GitHub App with Contents read and write and nothing else: no Workflows permission, no webhook, installable on the owner's account only, installed on chosen repositories | Owner |
| GitHub | The fence: rulesets that let only bypass actors touch any branch outside one prefix, and any tag. The app is not a bypass actor | Owner |
| Host | The app's private key, and a small helper that turns it into a one-hour token for one repository. Both outside every folder a sandbox can write | Owner |
| Host | An `sbx` secret stored for one sandbox, whose source is the helper's command, so no token is written to disk | Owner |
| Sandbox | A placeholder, by Docker's docs. The proxy adds the real token on the way out | `sbx` |
| Push kit | An HTTPS push address for the clone, and notes telling the agent which branches it may push | Template |

**Token helper (draft, tested offline only)**

- File: `~/projects/visual_explainer/push-proof/mint-agent-push-token`, 86 lines of POSIX shell, kept outside the project. A draft for the owner to read before use.
- It follows GitHub's documented steps: sign a short-lived RS256 JWT with the app's key, look up the app's installation on the repository, and ask for an installation token. The request names the one repository and `contents: write`, so the token is narrowed when it is made, whatever the app is installed on.
- It needs only `openssl`, `curl` and `jq`. All three are in `/usr/bin` on the owner's Mac (LibreSSL 3.3.6, curl 8.7.1, jq 1.7.1).
- Care taken: it prints the token and nothing else; the JWT goes to `curl` on standard input and not in its arguments; it refuses a key file that others can read; and it sets its own `PATH`, because `sbx` runs a stored command from a fresh temporary directory.
- Why a script and not an existing tool. Whatever makes the token reads the app's private key. GitHub's page gives a Bash example that needs only `openssl`. The tools found earlier are third-party and none was reviewed. A short script the owner can read was judged the smaller risk; the cost is that the template owns it.
- Tested offline with a throwaway key and `curl` replaced by a stub, under macOS `/bin/sh` and `/bin/dash`, 22 checks: the JWT's shape, claims and signature; the request body; standard output and error; and eight refused inputs. Not run: any call to GitHub, and `shellcheck`, which is not installed on the host.
- Left out on purpose: the API version header. A helper read `2026-03-10` on GitHub's page; it was not otherwise checked, and the header is optional.
- Open: where the helper lives in a scaffolded project. The `sbx` help says such helpers must stay outside writable sandbox mounts and be named by an absolute path outside shared workspaces. In clone mode the sandbox cannot write the host repository, but a merged agent branch could change a helper kept in it, and the daemon would then run that next to the app's key. So it should be installed outside the repository; how is not designed.
- Open: where the key is kept. A file only the owner can read is enough for the proof. GitHub's page advises a key vault. 1Password, which the owner leans toward for the signing key, is one candidate and was not looked into for this.
- Open: one app for all the owner's projects, or one for each project. One app is less to set up, and each token is still narrowed to one repository; but its key can make tokens for every repository the app is installed on.

**How the token reaches Git: three routes, none run**

1. The built-in `github` service: `sbx secret set github --sandbox <name> --command '<helper> …'`. Documented, and Docker's Git page says that in clone mode the agent can be asked to push to `origin`. It sends the token to six domains, `api.github.com` among them. How it is presented to Git is not documented. Try first.
2. A custom secret (`sbx secret set-custom`, marked experimental) bound to `github.com` alone, in the `Authorization` header. By the help and the docs, the sandbox holds a placeholder and the proxy swaps it for the value only in that header and only for that host, so calls to `api.github.com` would carry no token. The catch: GitHub's docs give Git the token as a Basic-auth password, which encodes it, and the docs describe the swap for a placeholder that appears in the header as it is. Whether GitHub accepts a Bearer header for Git is not stated on the pages read. Try second.
3. A credential declared by the kit under its own service name. The docs conflict on whether `sbx` honours the field Git needs (Push research). Try last.

- A per-sandbox deny may close the API without any of that: `sbx create --deny-network api.github.com`. Run in the image-build proof on a sandbox with no `github` secret: requests to `api.github.com` got HTTP 403 in a session and during the kit's install hook, and the rule went away with the sandbox. Not run: whether it holds against the built-in service once a `github` secret is stored. Setup at creation no longer needs that host: the sandbox's tools come from the kit's image (decided item 18), and there setup contacted no host (Image-build proof).
- The clone's remote. The clone carries the host's `origin` (Clone-mode proof). If that is an SSH address, a push would go through the forwarded SSH agent, which holds only the signing key, and GitHub would refuse it. So the kit gives the clone an HTTPS push address.

**The fence (composed from GitHub's rules; not run)**

- A branch ruleset that targets every branch except the agent's prefix (`agent/**/*`, and perhaps `agent/*`), with the three restrict rules: creations, updates and deletions. Its bypass list holds the repository admin role, which is the owner, and Dependabot.
- A tag ruleset with the same three rules on every tag. A ruleset targets branches, tags or pushes, one kind each, so tags need their own.
- `main` keeps its own ruleset: a pull request and signed commits, with no bypass.
- The fence binds everyone who is not on the bypass list, not only the app. The template ships Dependabot, which opens branches of its own, so it goes on the list; GitHub's page names it as an actor that can be given bypass. A workflow that pushes would need the same thought. That the restrict rules bind a GitHub App at all is not stated on the pages read; the proof's second stage is there to find out.
- Why fence everything and not only `main`: a token free to push to any other branch could add commits to another actor's open pull request, such as one of Dependabot's. That is the previous agent's reasoning.
- Workflow files. File-path rules exist only in push rulesets, which GitHub describes for private and internal repositories. On a public repository, keeping the agent out of `.github/workflows` rests on the app not holding the Workflows permission. That GitHub then refuses such a push is still not stated on any page read.
- Plans. Three reads found no plan named for rulesets on a personal account's repositories. The proof uses a public repository. The ruleset page in the repository's settings is expected to say if a rule will not be enforced.

**The owner's steps, in two stages**

None of these is an agent's to take, and no key or token goes into a chat. The labels in steps 2 to 4 are from GitHub's pages on registering and installing an app and on private keys, read on 11 Dec through fetch helpers.

Stage 1, does a narrowed app token push at all:

1. Create a throwaway public repository with a README and nothing private in it.
2. Register a GitHub App on the personal account: profile picture, Settings, Developer settings, GitHub Apps, New GitHub App. A name of at most 34 characters that is unique across GitHub; the throwaway repository's address as the homepage, which GitHub's page allows; Active deselected under webhooks; under Permissions, Contents set to "Read & write" and every other permission left at "No access"; "Only on this account"; then Create GitHub App. Note the app's client ID. The page does not say where it is shown; from memory, on the app's settings page.
3. In the app's settings, generate a private key; it downloads as a PEM file, and GitHub keeps only the public half. Move the file to a folder outside every project and make it readable by the owner only.
4. Install the app: in the app's settings, Install App, then Install next to the account, "Only select repositories", the throwaway repository, Install.
5. Read the draft helper, then copy it next to the key.
6. Check it on the host without showing the token, by piping its output into a character count.
7. Tell the agent the repository's address. With the owner's go-ahead the agent clones it into a scratch folder and creates a throwaway clone-mode sandbox there.
8. Store the secret for that sandbox: `sbx secret set github --sandbox <name> --command '<helper> <client ID> <owner>/<repository> <key file>'`. Whether a sandbox's secret can be stored before the sandbox exists is not known, so this comes after step 7.

Stage 2, the fence, only if stage 1 pushes:

9. Add the two rulesets above to the throwaway repository.
10. Open a pull request from a branch the agent pushed, and leave it open, for the merge test.

Afterwards the owner deletes the app, its key and the repository, and the agent removes the sandbox and its scratch folder.

**What the proof has to show**

- Stage 1: a push to a new branch works over HTTPS, by route 1, else 2, else 3; the long token survives the proxy; the sandbox holds only a placeholder; a second sandbox gets no token; what the token does on `api.github.com` from the sandbox, with harmless reads only; whether `--deny-network api.github.com` stops that and leaves the push working (with no secret stored the deny held; Image-build proof); and whether aqua's attestation check still passes when the proxy puts the app's token on its call. GitHub's installing page says an app always has read access to public repositories, which points toward yes.
- Stage 2: a push under the prefix works, and so do a force-push and a delete there; a push to `main`, to another branch, to a Dependabot-style branch and to a tag is refused; a push that changes a workflow file is refused; and through the API with the app's token, whether merging the open pull request, creating a release and sending a `repository_dispatch` are refused, each recorded.
- After removal: the sandbox's secret is gone. The `sbx rm` help says it removes them.
- Not in this proof: `codex` and `pi`, the kit itself, and a private repository.

## Current project

Path: `~/projects/new_app_scaffolding_skills` (GitHub `iadknet/new-app-scaffolding-skills`), `main` at `0d069ea`, 127 tracked files. Local `main` is 3 commits behind `origin/main`.

- Two near-identical POSIX shell initializers (180 and 148 lines) copy a template and substitute `__PROJECT_NAME__` with `sed`.
- Two templates, `agent-project-scaffold` and `go-project-scaffold`. 11 files exist in both and have diverged.
- A PRD workflow is wired into the base: 496 lines of `prd-*` scripts, five skills, a seeded PRD. `make check`, the pre-commit hook and `AGENTS.md` depend on it. Init needs Node 22.20+ and `npx skills@1.5.23`.
- The project ships no agent sandbox. `docker-bootstrap` containerizes an application (Minimus, Compose, Trivy); it is unrelated.
- The owner already runs the project in `sbx`: `sbx ls` shows a stopped sandbox named `claude-new-app-scaffolding-skills` with this project as its workspace. Leave it alone.
- Tools are pinned in Aqua with enforced checksums. Tests are 1,839 lines of Bats.
- Tools install into `.tools/` inside the repo: Aqua's root defaults to `.tools/aqua`, and `uv` installs pre-commit and the skill scanner into `.tools/bin`.
- In the agent template, `uv` is run only to install pre-commit and the Cisco skill scanner. Node is run by `dependency-policy-check`, so it stays without the skills.
- Hooks: `make setup` copies `scripts/pre-commit-hook` to `.git/hooks/pre-commit`. That launcher runs `.tools/bin/pre-commit`, and `.pre-commit-config.yaml` holds two local commands: `make project-precommit` and `scripts/skill-check --require-tools`. The project adopted pre-commit on purpose (commit `9f6c3d9`) and later made the launcher repo-relative (`9f5b531`).
- The five workflow skills are in `assets/project-skills`: `prd-create`, `prd-implement`, `prd-review`, `project-workflow`, `public-repo-readiness`.
- Besides copying files, the agent initializer does five things: installs the workflow skills into each chosen agent's path with `npx skills@1.5.23` under a 7-day npm age gate, writes `CLAUDE.md` (containing `@AGENTS.md`) when Claude Code is chosen, runs `chmod +x scripts/*`, runs `prd-check` and `policy-check`, and runs `git init -b main`.
- A worktree at `.claude/worktrees/gruntwork-boilerplate-migration-fec2ca` holds no work and is now stale. A second worktree, `~/projects/new_app_scaffolding_skills-go-neutral`, is on `refactor/go-project-scaffold`.

## Proposed design

**Superseded in part on 12 Dec (decided item 20); see Current design.** Changed: two kits, no pre-commit framework, no deny-all README step, push deferred, a `main` ruleset in the baseline. The rest stands.

Proposed by the previous agent. The owner saw the layer design in its Boilerplate form and raised no objection, but has explicitly approved only what is listed under Decided by the owner: the Copier choice, the `sbx`-only scope, the workflow living in the sandbox only, keeping the skill scanner, both kits living in each scaffolded project, pushing staying with the owner by default, a dedicated signing-only key, the machine-wide route for that key's agent, clone mode, the setup step run by the kit, `make setup` installing every tool, push designed as an optional kit and proven first, and the sandbox's tools built into the project kit's image.

| Layer | When | Contents |
|---|---|---|
| Base | Always | Sandbox kit, security baseline. Where baseline agent instructions live is open (decision 10) |
| Stack | One question: none or Go | Go files; replaces the second scaffold. Also renders the Go stack kit (see Kit architecture) |
| Workflow add-on | Off by default | A second mixin kit with the five skills and the PRD scripts, added with another `--kit`. With the kits in each project, Copier renders the kit's directory into the project when the workflow answer is yes, and no workflow files outside that directory |

**What the workflow decision removes from the base template**

Found by reading the agent template; nothing has been removed yet.

- `docs/prds/` (7 files) and the five `scripts/prd-*` files (496 lines).
- The `prd-check` lines in the `Makefile` and in `scripts/project-precommit`. The second one is the commit-time check (`prd-check --staged`), so the workflow is no longer checked at commit or in CI.
- The PRD rules in `AGENTS.md`. They move into the workflow kit's instructions. By the proof, under `claude` the agent reads a kit's instructions on demand, so these rules will not always be in its view, and "Sandbox only" rules out a repo file for them.
- The initializer's `npx skills@1.5.23` step.

Not removed, because the owner keeps the skill scanner: `scripts/skill-check`, `scripts/install-skill-scanner`, the skill lines in the `Makefile` (setup, the `skill-check` target, and `check`), the `skill-security` CI job, and the second hook in `.pre-commit-config.yaml`. In the image-build proof the download half of `scripts/install-skill-scanner` moved into the project kit's download script and that file went away; the scanner itself stays either way.

Three things remain in a project that uses the workflow: the workflow kit's directory, the `--kit` line for it in `make sandbox` (a Copier answer sets both), and the PRD documents the agent writes, which are project content.

**Copier specifics**

- The template uses no tasks, migrations or Jinja extensions, so `copier copy` and `copier update` run without `--trust`.
- Without tasks, the initializer's side effects need a new home. `git init` becomes a README step. `CLAUDE.md` was to become a conditional file; with the agent now chosen per sandbox, whether it is rendered at all follows decisions 8 and 10. Executable bits come from the template's own file modes. Skills come from the workflow kit, so the install step goes away.
- Commit `.copier-answers.yml` in every generated project and tag template releases; `copier update` needs both. The template must contain a file named `{{ _copier_conf.answers_file }}.jinja`.
- A file the project owns after the first render, such as its own `AGENTS.md`, goes in `_skip_if_exists`.
- Both shell initializers are deleted.
- Most Bats tests are replaced by a CI job that renders each answer combination and runs the result's `make check`.

**Sandbox**

- Every kit the template renders is a mixin, because `sbx run --kit` accepts mixins only. The agent's own kit is the workload they attach to. See Kit architecture above for the full split.
- A v3 kit is a descriptor, `<name>.yaml`, with an optional `<name>.dockerfile` beside it. In the proof, `sbx` v0.56.0 accepted `network-policy@2`, `agent-skill@1`, `lifecycle@1` and an optional `agent-context` request (see Kit proof).
- The kit declares network rules in two phases. Install rules are open only while the kit's install hooks run, and close before the agent starts. Runtime rules are what the agent can reach. With the tools in the kit's image (decided item 18) the project kit needs no install rule for them.
- A `make sandbox` target wraps `sbx run <agent kit> --clone --name <project>` with one `--kit <dir>` per mixin the project uses. The agent is a `Makefile` variable holding a pinned reference. `--clone` is the owner's choice of 11 Dec (decided item 14). The clone-mode proof ran `sbx create` with `--clone` and two `--kit` directories; `sbx run` was not used.
- The project kit has one install hook that runs `make setup` in the clone. Chosen by the owner on 11 Dec (decided item 15). The previous agent's details, not the owner's: it runs as the agent user, with `WORKSPACE_DIR` listed under its `env`. The setup proof ran it. In a sandbox the kit's image already holds `aqua` and every tool; the hook first links them into the clone, and `make setup` finds them in place (decided item 18; Image-build proof). On the host and in CI `make setup` downloads every tool (decided item 16).
- By the CLI's help, a local kit directory is built inside a shared builder sandbox named `sbx-kit-builder`, which `sbx` creates on first use. Observed otherwise on the owner's machine: with a `docker` command on `PATH`, `sbx` builds a local kit in Docker Desktop on the host, also when its Dockerfile runs commands. The builder sandbox was used only when `docker` was taken off `PATH` (Image-build proof).
- The network policy preset is machine-wide, one-time CLI state, so the README carries one manual step: `sbx policy init deny-all`. Under that preset, outbound access is limited to what kits and explicit allow rules permit: the project kit, the agent's own kit, and any rules the user added. The owner's machine is not on that preset today: it has `sbx`'s default allow list (decision 15).
- **Risk, narrowed by clone mode:** in a direct mount, a kit directory inside the project sits in the read-write mount, so the agent can edit the rules of its next sandbox. In the proof, `sbx` created a sandbox from a local kit without asking about its network rule, the first time and after the kit was widened. With clone mode chosen (decided item 14), the agent's kit edits reach the host only as a branch the owner fetches. They take effect once the owner merges that branch or checks it out, so the owner's review of the fetched branch is the guard. The clone-mode proof showed it: a kit edit committed in the sandbox left the host's kit file unchanged and appeared only in the diff of the fetched branch. See open decisions 9 and 13.
- `sbx kit` and the `--kit` flag are marked experimental in the CLI, still so in v0.56.0, and the kit spec calls itself a draft, so the format may change.
- Do not use `sbxenv.yaml` yet: `sbx env` is experimental. The file can name commands that run on the host, so Docker's page says to keep it outside writable mounts. An earlier version of this handoff said it must sit outside the workspace, which was too strong: by the same page, a file directly in the root of a direct-mounted workspace is mounted read-only by default, while one in a subdirectory "can still be replaced by renaming its parent directory".

**Security baseline**

| Control in the current README | Proposal |
|---|---|
| Tool acquisition (Aqua, checksums) | Keep |
| Dependency integrity (`dependency-policy-check`, 255 lines) | Keep; review its size later |
| Dependency freshness (7-day gate, Dependabot cooldown) | Keep |
| Vulnerability scan (OSV-Scanner) | Keep |
| Secret scan (Gitleaks) | Keep |
| Actions hardening (actionlint, zizmor, `policy-check`) | Keep |
| Local and CI parity | Keep, minus PRD checks |
| Skill scanner (Cisco) | Keep, by the owner's decision. It scans skill files in the repo, which include the workflow kit's skills; the template repository's CI runs the same check (decision 6) |
| Agent sandbox | New |

## Verified facts

**Copier**

- Latest is v9.19.1 (13 Oct 2026), MIT, Python 3.11+. It is not in the Aqua registry.
- The `master` `pyproject.toml` lists 13 direct runtime dependencies. The release's own list and the transitive tree were not counted.
- Without `--trust`, a template that uses tasks, migrations or Jinja extensions fails with exit code 4.
- `copier update` renders the old template version, diffs it against the project, renders the new version, and re-applies the diff. It needs the answers file, Git tags on the template, and a Git repository as destination. Conflicts become inline markers by default.
- `copier check-update` exits with code 2 when an update exists.
- A second template is applied with its own answers file: `copier copy -a .copier-answers.<name>.yml <template> .`, then `copier update -a` with the same file.
- File and directory names accept Jinja, so files can be conditional. The docs recommend one template per Git repository.
- `_skip_if_exists` lists files that are rendered when missing and left alone when present.
- File modes: the v9.19.1 source (`copier/_main.py`) sets each rendered file's mode from the template and takes the executable bits from the template's Git index. This was read in the source, not run.
- 15 advisories since August 2025, 13 of them in 2026. All are patched by 9.19.0. Each needs a hostile template or a crafted template URL, and several broke the no-`--trust` boundary. Pin 9.19.0 or later and run only the owner's own template.
- Activity: 22 releases in the last 12 months; 83 commits in the last 90 days, about 30 of them non-bot.

**Docker Sandboxes**

- v0.55.2 was the latest release when read on 9 Dec. After the owner's upgrade on 10 Dec, `sbx version` reports v0.56.0. Proprietary, free for local use, needs `sbx login`. Hosts: macOS 14+ on Apple silicon, Windows 11, Ubuntu 24.04+.
- Each sandbox is a microVM with its own kernel and Docker engine. A host-side proxy injects credentials, so keys do not enter the VM.
- `sbx run` mounts the current directory read-write. `--clone` gives the agent a private clone instead.
- Kits: a local directory works with `--kit`. v3 is recommended (needs sbx 0.45+) and cannot mix with v2. A v2 kit is `spec.yaml` with `permissions.network.allow` and `deny`.
- Kit rules add to the user's policy, and a deny from any source wins.
- No file-based network policy is documented in the pages read. Per-sandbox rules are set with `sbx policy allow network --sandbox <name> <host>`.
- A kit can also be referenced as `git+https://github.com/<ORG>/<REPO>.git#ref=<COMMIT>&dir=<kit>`.
- A kit has no update command. The pin is bumped and the sandbox recreated.

From the CLI as installed before the upgrade (v0.50.1, a Homebrew cask named `sbx`, separate from Docker Desktop):

- `sbx run --kit` takes "a mixin; directory, ZIP, git, or OCI" and can be repeated. A local kit path must be explicit, such as `./my-kit`. Extra workspaces take a `:ro` suffix.
- `sbx kit` has `validate`, `sign`, `verify`, `provenance` and `builder` subcommands. Source-form kits (a local directory or Git reference) build inside the shared `sbx-kit-builder` sandbox. That is the help's wording; on the owner's machine they built in Docker Desktop (Image-build proof).
- Read again on 11 Dec in Docker's kit authoring pages: tools belong in the kit's Dockerfile, at image build, so every sandbox reuses them; install hooks run once at creation and startup hooks at every start. A mixin's image carries only the files its Dockerfile adds or changes. A download in the Dockerfile uses the builder's network and needs no rule in the kit. By the kit spec, the descriptor's directory is the root of the build context.
- `sbx policy profile` only lists profiles "provided by remote governance policies". It is not a way to keep a local policy in a file.
- `sbx settings ls` shows these defaults: `kit.allowLocalKits` true, `kit.requireSignature` false, `kit.allowedSources` `["docker.io/","dhi.io/"]` (as listed on 10 Dec; an earlier reading showed only `docker.io/`), `skills.defaultMode` `readonly`. The last one is the host's upper limit for sharing its skills store with a sandbox; the agent kit's own mode and a non-empty store also decide whether it is linked in.

From the upgraded CLI's help text (v0.56.0, 10 Dec):

- `sbx create` makes a sandbox without attaching to the agent. It takes `--kit` (marked Experimental; "must be a mixin; directory, ZIP, git, or OCI"), `--kit-arg` for arguments a kit declares, `--clone`, `--deny-network` for a deny rule on that sandbox only, `--skills off|readonly|readwrite`, and `--mount` for `host-mount@1` paths.
- The three `sbx kit` subcommands whose help was read (`validate`, `inspect` and `builder`) print "EXPERIMENTAL: this command may change or be removed in future releases." `sbx kit inspect --resolved` merges a kit's `extends:` parent. That is a way to build one kit on another; it was not read in the spec.
- `sbx policy check network [--sandbox <name>] <host>` says whether the policy would allow a host and which rule decides, and changes nothing. `sbx policy approval ls`, `inspect` and `respond` handle pending approvals.
- `sbx settings ls --format json` describes `ssh.agentSocketPath` as an "Optional fixed host SSH agent socket path" and says that when empty, `sbx` "uses each client's current SSH_AUTH_SOCK"; a change needs a daemon restart for existing forwarders. It describes `ssh.agentForwardingEnabled` as letting sandboxes list keys and sign, but not add, remove or lock keys.
- `sbx rm` also removes the Git remote that clone mode added to the host repository and the secrets scoped to the sandbox. It asks for confirmation unless `--force` is given. `sbx template rm` refused to run with stdin closed until `--force` was added (observed).
- Read on 11 Dec: `sbx secret set-custom`, marked experimental, stores a secret keyed on hosts and an environment variable instead of a service. The sandbox gets a placeholder, and the proxy swaps it for the real value in the named request headers of requests to those hosts only. It takes `--sandbox`, `--host` (repeatable, with wildcards), `--header`, `--env` and `--command`.
- Read on 11 Dec: a `--command` secret runs from a fresh temporary directory on the host, and the help says its helper must stay outside writable sandbox mounts and be named by an absolute path outside shared workspaces. `--no-verify` skips the check that runs the source when it is stored.
- Read on 11 Dec: `sbx create --deny-network` adds a deny rule for the new sandbox only, and the help says a local deny can only narrow what a sandbox reaches. `-t` or `--template` names the container image for the sandbox. `sbx template save` stores a snapshot of a sandbox as a template.

Observed in the image-build proof (v0.56.0, 11 Dec):

- With a `docker` command on `PATH`, `sbx` builds a local kit directory in Docker Desktop's builder on the host, and `docker buildx history ls` lists the build. Without one it builds in the `sbx-kit-builder` sandbox. `sbx kit validate` runs the build.
- A build in Docker Desktop is outside `sbx`'s proxy and policy: it reached two hosts that the machine's policy denies to sandboxes. The builder sandbox's own kit allows all hosts, and its traffic shows in `sbx policy log sbx-kit-builder`.
- `sbx kit builder rm --force` removed the builder sandbox and left its volume; `sbx volume rm` removed that.
- Files beside a kit's descriptor are in its build context. Only the final stage's files reach the sandbox. A mixin image's `ENV` reaches `sbx exec` sessions and not install hooks.
- `docker.io/sbx/claude` (`sha256:b5b49f12…`) is Debian 13 (trixie) with glibc 2.41.
- An unchanged kit folder is reported "cached" and the sandbox reuses the assembled image. A change to the descriptor alone rebuilds in seconds from Docker's layer cache. A change to a file the Dockerfile copies reruns the steps after the copy.
- `sbx create --deny-network <host>`: listed for the sandbox by `sbx policy ls <name>`; requests got HTTP 403 in sessions and in install hooks, were logged as blocked, and left no pending approval; the rules were removed with the sandbox.
- `docker buildx history inspect <id>` shows the digests of the base images a kit build used and a provenance attachment.

Observed on the owner's machine (v0.56.0, 10 Dec, with `sbx policy ls` and `sbx policy check network`, which change nothing):

- The machine's own policy (`local-policy`) has 195 allow rules that apply to every sandbox, and anything no rule decides is denied. Its rules carry names such as `default-code-and-containers`, `default-package-managers` and `default-ai-services`.
- Allowed for every sandbox: `github.com:443`, `api.github.com:443`, `ssh.github.com:443`, `codeload.github.com:443`, `raw.githubusercontent.com:443`, `proxy.golang.org:443`, `sum.golang.org:443`, `registry.npmjs.org:443`, `pypi.org:443`, `files.pythonhosted.org:443`, `crates.io:443`, `static.crates.io:443`, `dhi.io:80`, `api.anthropic.com:443` and `api.openai.com:443`.
- Denied: `github.com:22` and `deb.debian.org:80` (the agent kits add the second). So the check treats the port as part of a rule.
- Each existing sandbox has its own policy of source `kit`: 7 allow rules for each of the two `claude` sandboxes and 15 for the `codex` one.

From the kit spec v3 (`docs/spec/SPEC-v3.md` and its capability pages, read 8 Dec 2026; the spec is a draft):

- Descriptor: starts with `# syntax=docker/sandbox-kit:3`, then `schemaVersion: "3"` and `kind: workload` or `mixin`. The recipe is a Dockerfile, `<name>.dockerfile` beside the descriptor or an inline `build:` block. A mixin may have no recipe. The descriptor's directory is the root of the build context.
- `network-policy@1` and `@2`: separate `install` and `runtime` lists, each with `allow` and `deny`. Allow entries union across kits and deny wins. `@2` can also limit a host to given HTTP methods and paths.
- `lifecycle@1`: `install` hooks run once when the sandbox is created, `startup` hooks on every boot, and `files` are written at absolute paths with `overwrite` defaulting to true. A hook sees only the environment variables it declares; `WORKSPACE_DIR` is available to declare when the workload accepts `sbx@1`.
- `agent-skill@1`: a skill directory in the kit's image, exposed at `<skills directory>/<name>`. The agent's kit declares the skills directory with `agent-skills@1`; the spec's example is `/home/agent/.claude/skills`. So a kit's skills land in the VM's home, not in the repo, and a skill mixin need not know which agent uses it. An existing skill of the same name is not overwritten; the request fails instead.
- `agent-context@2`: instruction text inline in the descriptor. Without a `directory`, the runtime places it "beside the workspace, outside the checkout". Text from a mixin is by default written to a per-kit file that the agent's instruction file links to.
- Approval gate (section 7.4): a consumer that gates updates must stop for approval when a kit widens network access, credentials or skills-path access. Lifecycle hooks and agent context are not part of that gated surface.
- In the v3 pages read, no capability writes into the repo by itself. A hook or `files` entry can, if it targets the workspace path. Other capability pages, including `host-mount@1`, were not read. The v2 `files/workspace/` folder did write into the workspace.

**Agents, composition, credentials and signing** (read 10 Dec 2026; nothing here was run, for what was run see Kit proof)

- The installed CLI lists these agents: claude, codex, copilot, cursor, devin, docker-agent, droid, gemini, kiro, opencode, shell. Pi is not a built-in name. Docker publishes a v3 `pi` workload at `docker.io/sbx/pi` (tags up to 1.8.0, 10 Dec), run as `sbx run docker.io/sbx/pi:<tag>`. Pi's own docs still show `--kit docker.io/sbx/pi-kit:latest`; that name is published from the community repository's v2 source, and a v2 kit cannot mix with v3 mixins.
- Docker's docs: built-in names such as `claude` and `codex` select v3 kits and accept v3 mixins; they resolve to `docker.io/sbx/<name>:latest`; a version tag or digest pins one. "A sandbox keeps the kit configuration it was created with."
- Docker's capability table gives the first `sbx` release that supports each capability in local sandboxes: `network-policy@1` and `@2`, `credential@1`, `lifecycle@1`, `agent-skills@1` at v0.45.0; `agent-skill@1`, `git-identity@1`, `ssh-agent@1` at v0.48.0; `host-mount@1` at v0.50.0; `agent-context@2` at v0.51.0. Local startup hooks run alongside the agent and do not block its launch.
- Published descriptors, read from the registry manifests' `vnd.docker.sandbox.kit.descriptor` annotation:

  | Kit | SSH agent | GitHub hosts allowed | Skills directory | Instruction file | Runtimes |
  |---|---|---|---|---|---|
  | `sbx/claude` latest (2.1.341) | `ssh-agent@1`, unrestricted, optional | None | `/home/agent/.claude/skills` | `CLAUDE.md` | Python, `uv` |
  | `sbx/codex` latest (0.175.0) | `ssh-agent@1`, unrestricted, optional | `github.com`, `api.github.com`, `codeload.github.com`, `release-assets.githubusercontent.com` | `/home/agent/.agents/skills` | `AGENTS.md` | Python, `uv` |
  | `sbx/pi` latest (1.8.0) | Not requested | None | `/home/agent/.agents/skills` | `AGENTS.md` | Node, npm |

  None of the three declares a `github` credential or `git-identity@1`. A session in a `claude` sandbox still had a placeholder `GH_TOKEN` (see Setup proof). All three ship Git, the GitHub CLI (`gh`), Make, Docker, `jq`, `ripgrep` and an SSH client; none ships Go, Rust or a browser. The older `sbx/claude:2.1.267`, which Docker's docs table still names, declares neither `agent-skills@1` nor `ssh-agent@1`, so grants differ between tags.
- All three latest descriptors allow `deb.debian.org:80` and `dhi.io:80` at runtime. Their instruction text says packages install with `sudo apt-get`, that `sudo` needs no password, and that the DHI apt repository carries versioned toolchains, naming `golang-1.26` and `nodejs-24`.
- `ssh-agent@1`: the sandbox can list the host agent's public keys and request signatures; private keys stay on the host. A bounded entry (`unrestricted: false`) signs only the namespaces in `sign` and logs in only to the servers in `authenticate`; Git commit signing needs `sign: [git]` and no login. Entries for the same phase merge, and the result is unrestricted when any entry is. The runtime "SHOULD" let the user limit which keys a sandbox can use; whether `sbx` does was not found.
- `sbx` docs on the SSH agent: forwarding is on by default (`ssh.agentForwardingEnabled`), but a v3 sandbox gets a socket only if a kit requests `ssh-agent@1`. `ssh.agentSocketPath` fixes the host socket for every sandbox; the docs name the 1Password SSH agent as an example. Changing either needs `sbx daemon restart`.
- `git-identity@1` supplies the host's `user.name` and `user.email` as Git defaults in the sandbox. Its page says it "requests attribution, not authentication, signing authority or evidence of user review".
- `credential@1`: the kit names a service; the value comes from the host's store (`sbx secret set <service>`, optionally `--sandbox <name>` for one sandbox, or `--ref` for a 1Password reference). With `proxyManaged`, the sandbox sees a placeholder and the proxy adds the real value to requests for the `inject` domains. Injection is matched by domain, not by path. Kits not shipped with `sbx` need the user's approval of each credential and its domains, recorded in `~/.config/sbx/credentials.yaml`. `sbx` does not use `inject[].scheme` in v3 kits, only a header and format. The kit spec's example for Git over HTTPS uses exactly that field, so a kit of ours may not be able to present a token to Git (Push research).
- `network-policy@2`: an allow or deny entry can be bounded to HTTP methods and path globs on literal hosts. A bounded entry carries only matching HTTP requests. Docker's `gh` example notes that the proxy terminates TLS and can pass `*/git-upload-pack` while refusing `*/git-receive-pack`. "Port suffixes are ignored for allow-list membership."
- Docker's example kits in the spec repository include `git-signing` (bounded `sign: [git]`, sets `gpg.format ssh`, `gpg.ssh.defaultKeyCommand 'ssh-add -L'` and `commit.gpgsign true`), `github-ssh` (adds `authenticate: [git@github.com]` and `github.com:22`) and `gh` (a proxy-managed `github` credential with method-bounded API rules). With `ssh-add -L` as the key command, Git signs with the first key the agent lists.
- Workspace modes, from Docker's docs. Direct mount: the agent can write everything in the folder, including `.git/hooks/` and `.github/workflows/`; the docs say to treat the result "the same way you would treat a pull request from an untrusted contributor". Clone mode (`--clone`): the agent works on a private clone, the host repository is mounted read-only at `/run/sandbox/source` (still readable, including untracked files such as `.env`), and the host gets a `sandbox-<name>` remote to fetch from. A mounted host worktree gives the agent no Git access.
- Clone mode in daily use, from Docker's Git workflow page. The clone-mode proof later ran the fetch, stop and removal parts, and they behaved as described here.
  - The clone lives inside the sandbox, and the agent's changes "stay inside the sandbox until you fetch a branch or the agent pushes one to a remote". In the proof, a commit not fetched before `sbx rm` was lost with the sandbox.
  - The host fetches with `git fetch sandbox-<name>`, through the daemon socket. `sbx stop` makes that remote unavailable, and a fetch does not start the sandbox. `sbx rm` removes the remote entry.
  - The clone receives the host repository's remotes, such as `origin`. So the agent's clone points at GitHub. What keeps it from pushing is that it holds no GitHub credential and no key GitHub accepts for login (decisions 12 and 14), plus any network deny (decision 15).
  - `--clone` is fixed when the sandbox is created. Changing mode means removing the sandbox and creating it again.
  - The setting `clone.originFromSource` points the clone's `origin` at the read-only host repository instead. Not looked into.
- Read-only paths, from `sbx run --help` and Docker's usage page. Extra workspaces take the form `PATH[:TARGET][:ro]`. The help adds that "a read-only argument may name a single file, which holds that one path out of reach inside a workspace the sandbox can otherwise write". Extra workspaces are always mounted directly, also when the primary workspace uses clone mode; in clone mode a target must stay outside the clone directory and must not be `/run/sandbox/source`. The mount test ran the `:ro` form inside a read-write workspace.
- No command for a filesystem rule was found: `sbx policy allow` and `sbx policy deny` take only `network`. `sbx policy ls` shows the local policy with one filesystem read allow and one filesystem write allow. Docker's docs describe organization filesystem policies for governed accounts, which can block a workspace or extra mount.
- GitHub's docs: an SSH key is added as an authentication key or a signing key, and must be uploaded twice to serve as both. A fine-grained token's Contents write permission covers `PUT /repos/{owner}/{repo}/pulls/{pull_number}/merge`.
- Pi: npm package `@earendil-works/pi-coding-agent` 1.9.1 (10 Dec 2026), MIT, Node 22.19 or later; the earlier `@mariozechner` package stopped at 0.73.1 in May 2026. It follows the Agent Skills specification and reads `~/.agents/skills/` and `.agents/skills/`.

**1Password SSH agent**

From 1Password's docs, read on 11 Dec through a fetch subagent whose report the previous agent did not check against the pages. Nothing was run.

- On macOS the agent's socket is `~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock`. The docs suggest an optional symlink at `~/.1password/agent.sock`.
- Without a config file, the agent offers every eligible key (Ed25519 or RSA) in the built-in Personal, Private or Employee vault. `~/.config/1Password/ssh/agent.toml` narrows it to named items or vaults, with `[[ssh-keys]]` entries that take `item`, `vault` and `account`. The file applies to the agent on that machine as a whole. A setting per client is not described.
- Approval: by default once per key per application, subprocesses included, lasting until 1Password locks. Other choices are per terminal session, per request, all applications, and fixed lengths of 4, 12 or 24 hours. The prompt names the requesting process.
- Requests from an application that is not in the foreground are held back, with an "SSH request waiting" entry in the menu bar item. What happens to a request from a background daemon is not stated.
- When 1Password is locked the agent keeps running and asks to unlock on a request. Whether it lists keys while locked is not stated.
- "Keep 1Password in the menu bar" and "Start at login", under Settings > General, keep the agent running.
- Git commit signing with SSH keys is supported (Git 2.34 or later). 1Password has no signing-only switch for a key; how GitHub has the key registered decides that.

**Skill scanner**

- Package `cisco-ai-skill-scanner` on PyPI: Apache-2.0, Python 3.11 to 3.14, 24 direct runtime dependencies in 2.3.3 (among them `litellm`, `fastapi`, `uvicorn`, `openai` and `anthropic`). Latest is 2.3.3 (3 Dec 2026), which has cleared the project's 7-day age gate; there have been 12 releases since 30 Apr 2026. The project pins 2.0.13 (3 Aug 2026).
- Wiring today: `scripts/skill-check` runs `scan-all` over `skills`, `.agents/skills` and `.claude/skills` with `--recursive --check-overlap --use-behavioral --use-trigger --policy balanced --fail-on-severity high`. It runs in `make check`, in the commit hook (with `--require-tools`) and in the `skill-security` CI job. No LLM judge is used.
- With `--require-tools`, the script fails when the scanner is not installed, before it looks for skill directories. So a commit is blocked without the scanner even when there is nothing to scan.
- The repo root has an identical `skill-check` and a `skill-security` job in `test.yml`. They scan `skills/` recursively, which should include the five workflow skills under `skills/*/assets/project-skills`. This was read from the script's flags; no scan was run.
- The scanner's README calls it "best-effort". Its published benchmark (for 2.2.0, on 839 malicious and 545 harmless held-out skills) reports that rules without a model catch 7.7% of malicious skills at HIGH with a 4.0% false-positive rate. With the LLM judge, 66.7% reach review at MEDIUM or above (15.4% false positives) and 33.7% are blocked at HIGH. Every setup the README recommends uses the judge. Whether the "rules only" row matches this project's flags (2.0.13, with the behavioural and trigger analyzers on) was not checked.
- The judge is off by default. It needs an API key (`SKILL_SCANNER_LLM_API_KEY`) or a local model, and it sends skill content to that model. With `--use-llm` set, a judge that cannot start stops the scan with an error instead of passing on rules alone.
- The scanner also ships its own commit hook (`skill-scanner-pre-commit`, with `--install` for use without the pre-commit framework), a reusable GitHub Actions workflow with SARIF output, and `scan-repo` for a GitHub repository. The project uses none of these.

**Other**

- prek (v0.6.1) and lefthook (v2.3.2) are single binaries in the Aqua registry. prek reads `.pre-commit-config.yaml`.
- Claude Code's docs call a repo-committed dev container "a convention rather than an enforcement boundary". They also say it does not stop exfiltration of what is inside the container, including the credentials in `~/.claude`.
- Claude Code's native sandbox settings can live in `.claude/settings.json`. The sandbox fails open unless `failIfUnavailable` is set.

## Unverified

Check these before fixing file names or commands.

- Which of `agent-context@1` and `@2` `sbx` v0.56.0 applied in the proof. The proof kit declared both as optional with the same text, as Docker's examples do.
- Whether `codex` and `pi` place a kit's instructions the way `claude` did in the proof.
- How `sbx` chooses where to build a local kit, whether it can be told to use the builder sandbox, and what happens when Docker Desktop is not running. The image-build proof showed that a kit whose Dockerfile runs commands builds in Docker Desktop when a `docker` command is on `PATH`, and in the builder sandbox when none is.
- Clone mode with a started agent. The clone-mode proof used `sbx create` and `sbx exec` only. Not run: `sbx run` in a terminal, whether `sbx` asks anything there, and what an agent does when the commit hook refuses its commit.
- Why a sandbox with nothing attached was found stopped within about a minute, seen in the clone-mode proof and the mount test, whether an attached session keeps it up, and what the supported way is to start one for a fetch. `sbx exec` started it in both.
- Whether `sbx rm` without `--force` asks before removing a clone-mode sandbox. With `--force` it warned about unfetched commits and removed it.
- How later host commits reach an existing clone. `clone.originFromSource` is the documented setting; not tried.
- Whether a read-only path in a direct mount holds against root in the sandbox. `sudo` needs no password under `claude`, seen in the mount test; nothing was tried as root. With clone mode chosen, this matters only for read-only extra workspaces.
- Whether the 1Password SSH agent can serve as the dedicated signing agent for `sbx`: whether its approval prompt appears, and what it names, when the request comes through the `sbx` daemon; what a sandbox gets while 1Password is locked; and whether a sandbox then lists exactly the one key named in `agent.toml`.
- Whether `codex` and `pi` compose with our v3 mixins. The proofs covered `claude` only, with one mixin and then with two.
- Whether a sandbox with a forwarded key that GitHub accepts can log in and push over SSH. The signing proof got as far as GitHub's key login on `ssh.github.com:443` with a throwaway key; port 22 on `github.com` was closed. The login itself must not be tried with the owner's key.
- Whether a `deny` entry in a kit overrides an allow in the machine's own policy. The docs say a deny from any source wins; this was not run.
- Whether `sbx` can limit which keys of an agent a sandbox may use. The signing proof showed no prompt for the `claude` kit's optional request; creating the sandbox with `SSH_AUTH_SOCK` unset is the one way found to decline it.
- Whether `ssh.agentSocketPath` overrides the `SSH_AUTH_SOCK` of a shell that enters a sandbox later. The setting's own description suggests it does; it was not run.
- Whether `sbx` enforces a bounded `ssh-agent@1` grant when no kit asks for unrestricted use.
- Whether GitHub shows a commit signed this way as verified. From memory, not from a page read here: the key must be added to the account as a signing key and the commit's email must be one of the account's verified addresses.
- Whether a single-key SSH agent works for signing when it is set through `ssh.agentSocketPath`. Supplied through the creating shell's `SSH_AUTH_SOCK`, it worked in the signing proof, with `ssh-add -L` as the key command.
- Whether header injection works for Git over HTTPS on `github.com` (Docker's `gh` example injects `Authorization: Bearer` there), and whether path-bounded rules are enforced by the local proxy for Git's smart-HTTP requests.
- For the push kit: which stored secret and which domains apply when a kit declares the built-in service name `github` with its own narrower `inject` list.
- GitHub behaviour stated from memory, not from a page read here: a push that changes `.github/workflows` is refused when the token lacks the Workflows permission; push protection for secrets is available on public repositories; a ruleset with an empty bypass list also binds the repository's admin.
- How each stack's toolchain is installed in the sandbox and which hosts it needs. No stack kit was drafted. One candidate is the DHI apt repository that the agent kits already allow (see Kit proof).
- Whether `pi` under `sbx` can use a provider other than Anthropic.
- Whether `sbx` asks for approval of a local kit's network rules in an interactive terminal. In the proof, with stdin closed, it neither asked nor refused, on the first creation and after the kit was widened.
- Whether `kit.allowedSources` at its default refuses a Git kit reference. This matters only if a kit is referenced from outside the project; keeping the kits in each project avoids it.
- Whether the skill scanner handles skills laid out inside a kit directory. No scan was run on that layout.
- Whether a project's own edits to its kit, such as extra allowed domains, conflict on `copier update`. This is expected, not observed.
- How the sandbox gets the tools in the repo's `aqua.yaml`. Two candidates: a kit install hook that runs `aqua install` against `WORKSPACE_DIR` under install-phase network rules, or `make setup` run by the agent under runtime rules. The clone-mode proof showed the first is possible in clone mode: an install hook runs as root with the clone in place and `WORKSPACE_DIR` set. No tool was installed. The owner then chose a kit install hook that runs `make setup` (decided item 15). The setup proof ran it: `aqua` came from a pinned download in the kit's hook, `uv` from `aqua.yaml`, and the hosts used are listed there. Still open under it: where `aqua`'s pin lives, and whether that host list is complete under deny-all. The scanner adds to this: it is installed with `uv` from PyPI, so the sandbox needs `uv`, a managed Python download and PyPI reachable at the time it installs. The setup proof lists the hosts it used. Settled for the sandbox on 11 Dec: the tools, the scanner among them, come from the project kit's image, built from the same list (decided item 18; Image-build proof).
- What a `github` secret stored with `sbx` does for a sandbox whose kits declare no GitHub credential. Documented, not run: Docker's credentials and authentication pages list `github` as a built-in service. Its stored secret is injected by the proxy into requests to `github.com`, `api.github.com` and four other domains, the suggested value is the output of `gh auth token`, and the pages say the agent can then create pull requests. Sessions already carry the placeholder `GH_TOKEN` (see Setup proof). None is stored on the owner's machine: `sbx secret ls` on 11 Dec showed `anthropic` and `openai` only. If the injection applies to every sandbox, a stored secret lets a sandbox push over HTTPS, which the owner's "Keep pushing myself" rules out. Whether a kit can switch it off was not looked up.
- Push, all from Push research and none of it run: whether `sbx` injects a token into Git over HTTPS, and whether a v3 kit of ours can do it for `github.com` alone; whether a long installation token survives the proxy; whether an app left off a ruleset's bypass list is bound by the restrict rules, and whether those rules stop a pull request merge; whether a push that changes a workflow file is refused without the Workflows permission; whether an admin's fine-grained token carries the admin's bypass; and whether private repositories need Pro for rulesets.
- Whether a secret stored with `--sandbox` outlives its sandbox. In the setup proof the policy log and a pending approval's ID carried over to a new sandbox of the same name.
- Whether a kit can deny a host at runtime while allowing it during install. Needed if the project kit denies `api.github.com` (decision 15), since setup uses that host. Not needed on the image route: there setup contacted no host with `api.github.com` denied from creation (Image-build proof).
- Push design, none of it run: how `sbx` presents a stored `github` secret to Git over HTTPS; whether a custom secret bound to `github.com` alone can serve Git, which sends Basic auth, and whether GitHub accepts a Bearer header for Git; whether `sbx create --deny-network api.github.com` holds against the built-in `github` service (with no secret stored it held in sessions and in install hooks; Image-build proof); whether a sandbox's secret can be stored before the sandbox exists; whether aqua's attestation check passes when the proxy puts an app token narrowed to one repository on the call; whether the fence stops Dependabot and workflows that push unless they are on the bypass list; and the draft token helper against GitHub, which was tested offline only.
- The image route, after the image-build proof. Not run: `codex`, `pi` and an x86 machine; a started agent; the tool image built in the builder sandbox, where only a probe was built; a machine without Docker Desktop; the new download script on the Mac and in CI, since it ran only in the image build and in the sandbox; a real pin bump with new checksums; deny entries written in the kit, where the proof used the `sbx create` line; deny-all as the machine's policy; the Go template; whether a change to the download script alone rebuilds, which is expected because the Dockerfile copies it; and how old tool images and build cache get cleared in normal use.
- Whether tools installed on the Mac work inside the VM. This is expected to fail and was not tested: `.tools/` is inside the read-write mount, the host is macOS and the VM is Linux, so the Aqua links and the `uv`-installed pre-commit and skill scanner built on one side should not run on the other. The hook launcher is repo-relative, but it runs `.tools/bin/pre-commit`, so the hook has the same problem. The owner has run this project in `sbx` and may already know the answer. With clone mode chosen (decided item 14) the two sides no longer share `.tools/`, so this applies only to a project run in a direct mount; the clone needs its own install (decision 13).
- Whether the PRD scripts run from a kit's image. They take `docs/prds` relative to the current directory and find `prd-lib.sh` beside themselves, so they should work with the repo as the working directory; this was not tested. What reads `docs/prds/templates/` was not checked.
- Whether the `#ref=` part of a Git kit reference accepts a tag, or only a commit.
- Where the host's shared skills store lives and how it is filled.
- How to install Copier to the project's own standard (pinned and checksum-verified), for example hash-locked through `uv`.
- Whether changing an answer during `copier update` cleanly adds an optional layer. Keeping the kits in each project puts this on the main path, because the workflow kit is such a layer.
- Whether Dependabot bumps to template-owned lines (action SHAs) cause conflicts on `copier update`. This is expected, not observed.

## Open decisions for the owner

Each "Recommended" line is the previous agent's pick. The owner has seen the picks in chat, including the changed pick in decision 10 and the new decision 15 on 10 Dec. They confirmed three (decision 9, the kits in each project; decision 12, the owner pushes, to which they added on 11 Dec an optional push kit on the GitHub App route; decision 14, the dedicated signing key and its machine-wide route) and overruled one (decision 6, where the pick was to drop the scanner from generated projects). The rest are unconfirmed.

1. Closed: the sandbox is Docker Sandboxes, and generated projects are `sbx` only.
2. Same repository or a new one. The current name ends in `-skills`, which will no longer fit.
   - Recommended: a new repository that holds the one template in a subfolder (Copier's `_subdirectory`). With the kits in each project, all of them are part of that template, so there is no separate kit to version or pin.
3. Closed: the workflow add-on is a second mixin kit, and CI does not enforce the workflow. How a project gets that kit is now part of decision 9.
4. Closed on 12 Dec: Go becomes a `stack` answer in the one template, which adds Go to `aqua.yaml`, and there is no stack kit (decided item 20). The options are kept as the record.
   - Recommended: yes. It removes the 11 files that have diverged between the two scaffolds.
5. `docker-bootstrap`: keep, move to its own repository, or drop.
   - Recommended: move it out. It is a skill for containerizing an application and is unrelated to the agent sandbox.
6. Skill scanner. Closed: the owner keeps it ("I want to keep the skill scanner integrated somehow"), and it stays at commit time ("I want to block malicious skills as early as possible", decided item 20). `make check` and the CI job stay as today; that is the previous agent's reading, not the owner's words. The options are kept as the record.
   - Recommended: keep today's wiring in generated projects as it is (the script, `make check`, the commit hook and the CI job), and keep the same check in the template repository's CI. With the kits in each project, the workflow kit's skills are files in each project that uses the kit, so add the kit's skill folder to the scan roots; whether the scanner handles that layout is untested. One thing does change: both scanner scripts hard-code `.tools/` inside the repo, so where the scanner installs follows decision 11.
   - Coverage limit: this scan sees only skill files in the repo. A project that does not use the workflow kit has none, so it checks nothing until a skill is added. Skills linked in from the host's shared skills store are never scanned. If a kit is ever referenced from outside the project, its skills leave the project's scan too.
   - Not proposed: a scan inside the sandbox when it is created, by a kit hook over the agent's skills directory. It is the one place that would see everything the agent loads. It rests on untested `sbx` behaviour: the order of hooks and skill placement, whether a failing hook stops creation, and how the scanner gets into the VM.
   - Open, LLM judge: off today. The scanner's own figures say rules alone catch few malicious skills (see Verified facts). Turning the judge on needs an API key in CI and on each machine, sends skill content to a model provider, and makes the scan fail when the judge cannot start. Recommended: leave it off in generated projects, and let the owner decide whether the template repository's CI turns it on.
   - Open, cost: the scanner is installed with `uv` and brings Python and its 24 direct dependencies into every generated project, including those with no skills. `skill-check` could look for skill directories before it requires the tool, so the scanner installs only once there is something to scan. Not asked for by the owner.
   - With the setup step chosen (decided item 15), this cost is also paid each time a sandbox is created: `make setup` installs the scanner there, which needs `uv`, a managed Python and PyPI. In the setup proof `.tools/uv-tools`, which holds the scanner and pre-commit, was 547 MB of a 1 GB `.tools`.
7. Closed on 12 Dec: no runner. The commit hook stays, as a plain Git hook, and the pre-commit framework goes (decided item 20). The options are kept as the record.
   - Recommended: no runner, though the gain is smaller now that the scanner stays. The hook has two commands, `make project-precommit` and `scripts/skill-check --require-tools`. Both are local and run on every commit, so the existing launcher in `.git/hooks/pre-commit` can run them directly. That removes pre-commit, its config file and `scripts/install-pre-commit`. That script also copies the launcher into `.git/hooks/pre-commit`, so that step must move into `make setup`. `uv` stays, because it installs the scanner. Caveat: the project adopted pre-commit on purpose, and the reason was not found.
   - From the clone-mode proof: a kit that sets `core.hooksPath` system-wide makes Git in the sandbox ignore `.git/hooks`. The owner did not take that route (decided item 15): with the setup step, the launcher that `make setup` installs serves both the host and the sandbox, and no kit sets `core.hooksPath`.
   - Read on 11 Dec: both current templates install their hook in `make setup`. The agent template's `scripts/install-pre-commit` copies its own launcher into `.git/hooks/pre-commit`; it does not call `pre-commit install`, and it stops on a repo-local `core.hooksPath` other than `.githooks`. The launcher fails with "run make setup" when `.tools/bin/pre-commit` is missing. The Go template's `make hooks` sets a repo-local `core.hooksPath` to `scripts/git-hooks`. So the two stacks already differ, and a system-wide hook path from a kit would act differently on each.
   - With the setup step chosen (decided item 15), the runner also decides what each sandbox creation installs. Keeping pre-commit means `uv`, a managed Python and PyPI for it every time; no runner means the launcher alone. In the setup proof, creation with today's set took about a minute.
8. Closed: the agents are claude, codex and pi (decided item 10). Docker publishes all three as workload kits, so the template writes no agent kit. Still open under it: which tags to pin, and how the default agent is chosen.
   - Recommended: the agent is a `Makefile` variable holding a pinned reference, defaulting to `claude`. `sbx create` prints the digest it resolved, which can serve as the pin. The signing proof created sandboxes from a digest reference, and saw `latest` change digest within hours. The template holds no per-agent file: each agent kit sets its own skills directory and instruction file.
9. Closed: both kits live in each scaffolded project, rendered by Copier (decided item 9). "Both" meant the project and workflow kits; the further kits proposed under Kit architecture follow the same rule by the previous agent's extension. Still open under it: what those directories are called, and whether a second guard is added. With clone mode chosen (decided item 14), the first guard is the owner's review of the branch they fetch from the sandbox.
   - **Chosen, part of each scaffolded project:** one repository, and `copier update` is the only update path. Local kit directories are allowed by default on this machine. The rules sit in the project, where they are read and reviewed, and each project can add its own domains. The skill scanner has the workflow skills to scan. Costs: every project carries its own copy; a project's edits to its kit are expected to conflict on `copier update`; the optional workflow kit needs a Copier answer; and the agent can edit the kit, so it needs a guard, such as CODEOWNERS or a `policy-check` rule that flags changes under the kit directories.
   - **Set aside for now, their own repositories referenced by a pin:** one shared copy, and the agent cannot edit the kit, only the pin line. Costs: a pin in every project, a release step, the unverified `kit.allowedSources` setting, a second mechanism for project-specific domains, and a design spread over several repositories.
   - Why: it needs the least orchestration and rests on the fewest untested `sbx` behaviours, and a reader finds the whole design in one repository. It reverses the previous agent's earlier design, which had the workflow kit shared and referenced by a pin. It does not change the owner's "Sandbox only" answer: the workflow still reaches the agent only through the kit, and Copier only carries the kit's directory.
   - Limit of either option in a direct mount: a separate repository does not stop the agent changing its next sandbox, because the `make sandbox` line that names the kit is still inside the read-write mount. CODEOWNERS and `policy-check` act at review time, but an edit takes effect the next time a sandbox is created locally. `sbx` can hold a path read-only inside the mount, but in the mount test that held only for paths directly in the workspace root, and only against the sandbox's normal user. Clone mode, which the owner chose on 11 Dec, removes the mount: the agent's kit edits then reach the host only as a fetched branch, and take effect once the owner merges it or checks it out. The proof answered the `sbx` part for network rules, skills, hooks and instructions: with stdin closed, `sbx` created a sandbox from a local kit without asking, the first time and after the kit was widened (see Kit proof). An interactive terminal was not tried, and no kit declared a credential. Suggested: state this limit in the README, since naming a residual risk serves the portfolio purpose.
   - Later option, deferred by the owner's "not just yet": publish the workflow kit as a signed registry artifact (`sbx kit sign`, `verify` and `provenance` exist) and require signatures.
10. Where baseline agent instructions live.
    - **In the kit (`agent-context@2`):** outside the checkout, updated by bumping the kit, no `copier update` conflicts with the project's own edits. In the proof, under `claude`, the text did not go into the agent's instruction file. It went to a per-kit file, and `CLAUDE.md` got an index line with the kit's name and description and a note to read the file only when the kit becomes relevant. So the agent may never read it.
    - **A short `AGENTS.md` in the repo:** always in the agent's view, visible and reviewable, but it is the file projects edit most.
    - Recommended, changed after the proof (the earlier pick was "in the kit"): split by purpose. Rules the agent should always have in view go in a short `AGENTS.md` in the repo, listed in `_skip_if_exists` so the project owns it after the first render. Notes about the sandbox itself, such as where tools are and what the network allows, stay in the project kit. Rules that must hold are enforced by the commit hook and CI either way, not by instructions.
    - Cost of the new pick: Claude Code reads `CLAUDE.md`, and the current initializer writes one that imports `AGENTS.md`. With the agent chosen per sandbox, that file would always be rendered, which is a per-agent file in the template (decision 8 says there is none). Whether Claude Code still needs it was not checked.
11. Whether people also commit from the host. If commits happen only inside the sandbox, the host needs only Git, `sbx`, Make and Copier (which brings Python). If they also happen on the host, hook tools must exist in both places.
    - Recommended: support both, with host tools optional. With clone mode chosen (decided item 14), the two sides share no folder, so each installs its own tools. In a direct mount, the sandbox's tool install would have to sit outside the mounted repo so the two sides do not share `.tools/`.
    - With the setup step chosen (decided item 15), both sides get the hook and the tools the same way, by `make setup`.
12. Deferred on 12 Dec: push is put off, and the owner's fetch-and-review step is designed first (decided item 20). Before that, closed in part on 11 Dec. The default is still that the owner pushes and the sandbox gets no GitHub credential ("Keep pushing myself"). After the setup proof the owner wrote: "I'm feeling more and more like we should let the agent push, but only if we can severely limit what the token pushed into the container can do with absolute least privilege." Docs were read in answer; see Push research. Asked whether to design push as an optional kit on the GitHub App route, proven first on a throwaway repository, they answered "Yes, App route" (decided item 17). Still open under it: the proof, which waits on the owner's setup steps and go-ahead (Push design), and whether the owner turns the kit on for a project once it is proven.
    - **Fetch-only:** no GitHub credential. The owner fetches the agent's branch and pushes it. One manual step per task, which is also a review point.
    - **Push kit:** the three layers under Kit architecture. Two parts are untested (header injection for Git over HTTPS, path bounds on the local proxy), and the path bound does not hold under `codex`.
    - **Which credential, if push:** a fine-grained token is the owner on GitHub; a GitHub App is a separate actor that a ruleset can fence to one branch prefix; a deploy key is set aside. Chosen on 11 Dec: the app. See Push research for the comparison, for what no token limits (review comes after the branch is on GitHub), and for what a proof needs from the owner.
    - Chosen on 10 Dec: fetch-only, which stays the default. Chosen on 11 Dec: push is designed as its own optional kit, after a proof has covered the untested parts (decided item 17).
    - If the repository is public, a push publishes. Secrets that reach a pushed branch are exposed.
13. Closed: the agent works on its own clone (`--clone`). On 11 Dec the owner wrote "I changed my mind, let's just go with clone mode" (decided item 14). The options are kept as the record. The clone-mode proof ran it on `claude` (see Clone-mode proof). The route for the hook and the tools is closed too: the setup step ("Yes, setup step", 11 Dec; decided item 15). The setup proof ran that step (see Setup proof), and the owner then put the full tool download in `make setup` (decided item 16). Still open under it: where `aqua`'s pin lives, and how the owner reviews and fetches from a stopped sandbox, which is not designed.
    - **Direct mount:** edits show up in the host editor at once. The agent can write `.git/hooks/`, the kit directories and `make sandbox`, which is the self-edit risk in decision 9.
    - **Direct mount with read-only paths:** what the owner asked about on 11 Dec. `sbx` accepts read-only paths inside the workspace. In the mount test they held against the sandbox's normal user when they sat directly in the workspace root. A path under a writable parent did not hold, and `.git` must stay writable for commits, so `.git/hooks` and `.git/config` cannot be covered. Those run on the host when the owner uses Git in that checkout. Root in the sandbox was not tested. See Mount test.
    - **Clone mode:** the agent cannot write the host repository. Its changes to kits or hooks arrive only as a branch the owner fetches and reviews. Edits are not live on the host, and the host folder is still readable.
    - Cost of clone mode: a fresh clone has no `.git/hooks/pre-commit` and no `.tools/`, as the clone-mode proof confirmed. The commit hook and the skill scanner run on the agent's commits only if something puts them inside the sandbox. Not designed.
    - Two routes, both shown possible in the proof. **Hooks shipped in the kit's image**, with the kit's install hook setting `core.hooksPath`: this ran, and the hook refused a marked commit. **An install hook that acts on the clone**, for example `make setup` there: the clone is in place when install hooks run, and no setup was run. The first makes Git ignore the clone's own `.git/hooks`, so the two do not combine as they stand.
    - Neither route is enforcement: the agent is root in the sandbox, and `--no-verify` passed the kit's hook. The checks that hold are CI on the pushed branch and the owner's review of the fetched diff. Suggested: say so in the README.
    - Chosen by the owner on 11 Dec: **the setup step** ("Yes, setup step"). The project kit gets one install hook that runs `make setup` in the clone. Running it as the agent user and naming the clone through `WORKSPACE_DIR` are the previous agent's details. The previous agent first recommended the kit route, and changed to this when the owner asked which route is the most standard and needs the least bespoke work. Not run.
      - Why: the real hook runs tools from the clone and fails without them. So the kit route still needs a setup step in the clone, and only adds a second mechanism on top. The proof's kit hook needed no tools, so "it ran in the proof" said less than it seemed to.
      - One path everywhere: host, CI and sandbox all run `make setup`, and there is one launcher. Both current templates already install their hook this way (decision 7).
      - It is the documented shape. pre-commit's docs say that after cloning, running its install "should always be the first thing you do". husky and lefthook also install per repository. Dev containers run setup commands inside the container once the source is in place. Docker's kit patterns page uses an install hook "to finish setup once all the kits' files are in place". Git's docs describe `core.hooksPath` as the way to "centrally configure" hooks "instead of configuring them on a per-repository basis", which is the other shape.
      - What the kit route costs on top: a second copy of the launcher to keep in step, a Dockerfile and a hooks folder in the project kit, and a system-wide setting that makes Git look for hooks outside `.git/hooks`. Under it, `make setup` in the agent template is expected to report success while Git never runs the hook it installed. The Go template sets a repo-local `core.hooksPath`, which is expected to override the kit's. Neither was run.
      - Run in the setup proof: `make setup` from the kit's hook worked as the agent user; a failing hook stops creation; creation took about a minute and `.tools` about 1 GB; the hosts are listed there.
      - Found in the setup proof: `make setup` as it stands leaves most tools to be downloaded at the first commit, and in a sandbox that download fails, because sessions carry a placeholder `GH_TOKEN` that GitHub rejects. With every tool downloaded during setup, the commit hook passed.
      - Closed on 11 Dec: the full download goes in `make setup` itself (decided item 16). Changed for the sandbox the same day: there the tools come from the kit's image (decided item 18).
      - Open after the setup proof: where `aqua`'s own version and checksum are pinned for the sandbox, and whether the host list is complete under deny-all.
      - Follows from the choice, as reasoning and not run: the setup step runs the repository's own code while the kit's install-phase network rules are open. Once the owner merges an agent's branch, the next sandbox creation runs that branch's `make setup` there. So the install-phase hosts should be only what the tools need, and review before merge stays the guard.
    - To design: how the owner reviews and fetches. The review has to be on the diff before checkout, because running the agent's `make` targets on the host runs the agent's code there. Fetching needs a running sandbox, and one with nothing attached was found stopped within a minute in the proof. A `make` target that starts the sandbox and fetches is a candidate.
    - Residual risk to state in the README: untracked files in the project folder, such as `.env`, are readable from the sandbox through the read-only source mount.
    - Chosen: clone mode, in `make sandbox`. It turns the self-edit risk into a reviewed change and fits the owner's choice to push themselves. The kit proof adds to the case: `sbx` created a sandbox from a local kit without asking about its network rule, also after the kit was widened.
14. Closed: a dedicated signing-only key signs ("Dedicated signing key", 10 Dec). The owner first asked for commits "signed with my ssh key"; the dedicated key is theirs, but new. The route is closed too: the machine-wide setting ("Yes, machine-wide", 11 Dec), after the signing proof ruled out the per-sandbox route. The setting is untested and nothing is set up yet. The options are kept as the record.
    - **The everyday key, through the forwarded agent:** nothing to set up. Under `claude` and `codex` the sandbox gets unrestricted use of every key that agent holds, limited only by network rules.
    - **A dedicated signing-only key in its own agent:** one key to create and add to GitHub as a signing key, and a way to hand its agent to the sandbox (the machine-wide setting, below). The sandbox can sign and nothing else, whatever a kit requests. Commits still verify as the owner.
    - Chosen: the dedicated key. It is the only limit found that an agent kit cannot widen.
    - The owner's steps, none of which an agent should take: create the key; add its public half to GitHub as a signing key and not as an authentication key; load it into an SSH agent that holds no other key and listens on a fixed socket path; run `sbx settings set ssh.agentSocketPath <that socket>`; run `sbx daemon restart`. The two `sbx` commands are from the CLI's help; the setting's description says existing forwarders need the restart. GitHub's docs say a key must be uploaded separately for each use, so a key added only for signing should not be accepted for login. That last step is an inference and was not tried.
    - How the agent reaches a sandbox. Chosen: machine-wide. **Per sandbox**, with `make sandbox` setting `SSH_AUTH_SOCK` for its one `sbx` call: ruled out as a limit. In the signing proof a sandbox used the agent of whoever entered it last, and kept it across a stop and start. So one `sbx exec` from an ordinary shell is expected to hand it the everyday agent. **Machine-wide**, with `ssh.agentSocketPath` pointing every sandbox at the dedicated agent: chosen by the owner, and untested. It needs a daemon restart, and the owner's three existing sandboxes then see only the signing key; whether any of them relies on the everyday key is the owner's to say.
    - Follows from the choice: setting `ssh.agentSocketPath` to the dedicated agent's socket is a README step. First check after it is set: a sandbox created and entered from ordinary shells offers only the signing key, also after an entry from a shell with another agent.
    - Recommended on top, not confirmed: `make sandbox` refuses to start when the agent it sees does not hold exactly the expected key, which catches a machine where the setting is missing.
    - Open: how the dedicated agent is kept running. A plain `ssh-agent` on a fixed socket does not survive a reboot, and while it is down a sandbox with the signing kit cannot be created. Not designed. Docker's docs name the 1Password SSH agent as an example for this setting.
    - The owner's lean on 11 Dec, not a decision: "It sounds like 1password ssh agent might be a good option." What follows is from 1Password's docs, with nothing run (see Verified facts).
      - It fits the need: a fixed socket path, an agent that starts at login with the app, and a private key that stays inside 1Password.
      - It needs an `agent.toml` that names only the signing key's item. Without that file the agent offers every eligible key in the owner's personal vault.
      - That file covers the whole agent. If the owner already uses the 1Password agent for everyday keys, narrowing it to the signing item takes those keys out of it. Whether they do was not asked; ask before designing around it.
      - Risk for unattended commits: while 1Password is locked, a signing request waits for an unlock, so the agent's commit is expected to stall or fail.
      - Second risk: 1Password asks for approval per application and holds back prompts for requests from applications that are not in the foreground. Here the request comes through the `sbx` daemon. Whether a prompt appears, and what it names, was not tried.
      - By default one approval lasts until 1Password locks, so the prompt is not a check on each commit.
    - This decision is also what makes "the owner pushes" hold. The signing proof showed that a plain `claude` sandbox created from a shell with an SSH agent gets unrestricted use of it with no prompt (stdin was closed), and can reach GitHub's key login on `ssh.github.com:443`. With a key GitHub accepts for login, a push over SSH is then expected to work with no stored credential; that last step was not run. A key registered at GitHub for signing only cannot log in.
    - Found in the signing proof: a sandbox created with `SSH_AUTH_SOCK` unset never gets an agent, also when entered later from a shell that has one. That keeps keys from a sandbox that does not need to sign.
    - `ssh.agentSocketPath` and the daemon restart it needs are machine-wide and reach the owner's three existing sandboxes. That step is the owner's to take; an agent must not change it.

15. Closed on 12 Dec: the design targets Docker's default network policy, and the deny-all README step and the two GitHub denies come out (decided item 20). The options are kept as the record. New on 10 Dec, from the proof.
    - Today: the owner's machine has `sbx`'s default allow list, 195 hosts open to every sandbox, and the rest denied. A kit's allow entries only add to it.
    - **Leave it, and add denies in the project kit:** the kit names hosts this project's sandbox must not reach, such as `ssh.github.com` and `api.github.com`. Nothing machine-wide changes, and the other defaults stay open. Whether a kit's deny overrides the machine's allow was not run. `sbx create --deny-network` is a second way to deny a host for one sandbox; it ran in the image-build proof and held in sessions and during the install hook. The setup proof found that setup does need `api.github.com`: aqua's attestation checks call it.
    - **`sbx policy init deny-all`, the README step in the proposed design:** the kits become the full list of what a sandbox can reach. It is machine-wide, so it also narrows the owner's three existing sandboxes, and the kits must then list every host each stack needs.
    - Recommended: write the kits as complete allow lists so they work under deny-all, add the two GitHub denies to the project kit so the no-push boundary also holds on a machine with the default policy (the signing proof reached GitHub's SSH login through `ssh.github.com:443`), and keep deny-all as a README step the owner takes when ready. If push is added (decision 12), the deny for `ssh.github.com` stays, and `github.com` has to be reachable for Git. An agent must not change the machine's policy.
    - From the setup proof: setup needs `api.github.com` for aqua's attestation checks, so a deny for it has to leave the install phase alone. Whether a kit can do that was not run. The hosts an install-phase list needs are in Setup proof; one of them, `releases.astral.sh`, is not in the machine's default policy, and `api.osv.dev`, which the hook's dependency audit is expected to call, is not either. On the image route the install phase needs none of these hosts (Image-build proof).
    - Closed on 11 Dec: no denies for the tool download hosts, on the `sbx create` line or in a kit. The owner called it over-engineering (decided item 19).
16. Closed: the sandbox's tools are built into the project kit's image. On 11 Dec, asked "Do you want the tools in the kit's image, with `make setup` at creation left to link them and install the hook?", the owner answered "Yes, kit image" (decided item 18). The options are kept as the record. Both ran on `claude`.
    - **At creation (decided item 16 as it stood for the sandbox):** one path, `make setup`, for host, CI and sandbox, and nothing to build. In the setup proof it cost 58 seconds and 1 GB for each sandbox. The downloads pass through `sbx`'s proxy, which limits them to allowed hosts and logs them. Those hosts are open to the sandbox during every install phase.
    - **In the kit's image, with `make setup` at creation left to link the tools and install the commit hook (chosen):** Docker's documented split. In the image-build proof a sandbox took 14 seconds once the image existed, with no download; its tools come from the shared image, and the host's free space fell by 31 MB. Setup and the commit hook contacted no host, and the ten download hosts stayed denied for the sandbox from creation on. A changed pin file costs one rebuild, about 80 seconds here, and several gigabytes of host disk until old images and build cache are removed. With those denies in place, a pin changed inside a running sandbox fails setup; without them it is expected to be fetched.
    - What the image costs the security story: on a machine with Docker Desktop the downloads move to a build that `sbx` neither filters nor logs. Only the pins, the checksums and aqua's attestation checks guard them there. They guard them on the other route as well, where the proxy's host list and log come on top.
    - What the image costs the template: the pin files and one download script live in the kit's folder, `.tools` becomes a link in the sandbox, and CI has to follow. See Image-build proof for the nine files.
    - Recommended (previous agent): the image. The checks that decide what gets installed are the same on both routes, and the build's log shows them running. With the download hosts denied on the create line, the sandbox the agent works in gets less network, a faster start, and a setup that fails closed when a pin changes. Say in the README that tool downloads happen at image build, outside the sandbox policy. The owner chose it, and afterwards refused the denies (decided item 19).

## Considered and set aside

- **Boilerplate:** single binary in the Aqua registry, but no update mechanism. None was found in its docs or issue titles; issue #218, open since April 2025, asks for one.
- **Workarounds for Boilerplate:** referencing the baseline instead of copying it, and an update script built on Boilerplate's manifest. The owner chose Copier instead. Pinned references remain usable with Copier if update conflicts become a problem.
- **Cookiecutter:** no commits in 90 days. **cruft:** no release since December 2024. **projen:** most active, but limited to Node, TypeScript, Python, Java and CDK project types.
- **Direct mount with read-only paths:** `sbx` can hold paths read-only inside the workspace, but in the mount test only paths directly in the workspace root held, `.git/hooks` and `.git/config` cannot be covered, the list names paths one by one and sits on the launch line, and root in the sandbox was not tested. The owner chose clone mode (decision 13).
- **Deploy key for push:** one repository, SSH only, no expiry. Set aside on 11 Dec because it would have the forwarded SSH agent log in to GitHub, which the signing-only key is there to prevent. See Push research.
- **Downloading the tools when the sandbox is created:** `make setup` in the kit's install hook downloads every tool into the clone. It ran in the setup proof and worked: 58 seconds and a 1 GB download for each sandbox, with the ten download hosts, `api.github.com` among them, open to the sandbox during install. Its one advantage is that the downloads pass through `sbx`'s proxy, which limits and logs them. Set aside on 11 Dec, when the owner chose the kit's image (decided item 18).
- **Five kits (project, stack, signing, push, workflow):** proposed by the previous agent and never confirmed. Set aside on 12 Dec for two kits (decided item 20).
- **The pre-commit framework as hook runner:** its config held only two local hooks calling the project's own scripts. Set aside on 12 Dec for a plain Git hook (decided item 20).
- **A deny-all network preset as a README step:** by Docker's docs, as the reviewer read them, `sbx policy init` works only before a preset is set. Set aside on 12 Dec; the design targets Docker's default policy (decided item 20).
- **Running the skill scanner only in CI:** the reviewer's finding 4. Refused by the owner on 12 Dec: "I want to block malicious skills as early as possible."
- **Blocking the sandbox from the hosts its tools came from:** `--deny-network` for the ten download hosts on the `sbx create` line, so that a tool changed inside a sandbox fails setup and does not download. It ran in the image-build proof. Refused by the owner on 11 Dec as over-engineering (decided item 19).
- **A saved sandbox snapshot as the tool cache (`sbx template save`):** a snapshot of one sandbox that someone set up, for one agent. It is not built from the repository's pins, so nothing in the project says what is in it. Set aside on 11 Dec in favour of the project kit's own Dockerfile (Image or creation-time setup). A template image passed with `-t` costs in the same way: one image for each of the three agents.
- **A third-party tool to make the app's tokens:** the candidates listed under Push research were not reviewed. Set aside for a short script on GitHub's documented steps that needs only `openssl`, `curl` and `jq`, because whatever makes the token reads the app's private key (Push design).
- **Commit hook shipped in the kit's image:** the kit carries the hook and its install hook sets a system-wide `core.hooksPath`. It ran in the clone-mode proof with a hook that needed no tools. Set aside because the real hook needs a setup step in the clone anyway, and this would add a second launcher and a setting that makes Git look for hooks outside `.git/hooks`. The owner chose the setup step (decided item 15).
- **Sandboxes other than `sbx`:** a dev container, Claude Code's native sandbox and Codex's sandbox config. Ruled out by "sbx only".
- **Workflow as plain repo files with CI enforcement:** skills in the agent's own folder, PRD scripts in `scripts/` and `prd-check` in CI, delivered by a question in the one template or by a second template. Ruled out by "Sandbox only". This does not rule out Copier rendering the workflow kit's directory (decision 9).

## Related files

`scaffolding-boundaries.html`, beside this file, is the boundary map of the current design: the five places, what each holds, and what crosses between them. `scaffolding-boundaries.src.html` is its source.

`~/projects/visual_explainer/boilerplate-alternatives.html` is a visual comparison of the scaffolding approaches. It lists cruft without noting that it is dormant.

## Sources

- Copier: [configuring](https://copier.readthedocs.io/en/stable/configuring/) · [updating](https://copier.readthedocs.io/en/latest/updating/) · [comparisons](https://copier.readthedocs.io/en/latest/comparisons/) · [advisories](https://github.com/copier-org/copier/security/advisories) · [`_main.py` at v9.19.1](https://github.com/copier-org/copier/blob/v9.19.1/copier/_main.py)
- Docker Sandboxes: [overview](https://docs.docker.com/ai/sandboxes/) · [install](https://docs.docker.com/ai/sandboxes/install/) · [security](https://docs.docker.com/ai/sandboxes/security/) · [use kits](https://docs.docker.com/ai/sandboxes/customize/use-kits/) · [author kits](https://docs.docker.com/ai/sandboxes/customize/author/) · [kits v2](https://docs.docker.com/ai/sandboxes/customize/kits-v2/) · [network rules](https://docs.docker.com/ai/governance/local/network-rules/) · [environment files](https://docs.docker.com/ai/sandboxes/configuration/environment-files/) · [usage](https://docs.docker.com/ai/sandboxes/usage/)
- Docker Sandboxes, read 10 Dec: [agents](https://docs.docker.com/ai/sandboxes/agents/) · [credentials](https://docs.docker.com/ai/sandboxes/configuration/credentials/) · [authentication](https://docs.docker.com/ai/sandboxes/workflows/authentication/) · [Git workflows](https://docs.docker.com/ai/sandboxes/workflows/git/) · [isolation](https://docs.docker.com/ai/sandboxes/security/isolation/) · [default security posture](https://docs.docker.com/ai/sandboxes/security/defaults/) · [capability support](https://docs.docker.com/ai/sandboxes/customize/author/capabilities/) · [tool mixins](https://docs.docker.com/ai/sandboxes/customize/author/tool-mixins/) · [patterns](https://docs.docker.com/ai/sandboxes/customize/author/patterns/) · [base images](https://docs.docker.com/ai/sandboxes/customize/author/base-images/)
- Kit capabilities and examples: [credential@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/credential@1.md) · [ssh-agent@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/ssh-agent@1.md) · [git-identity@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/git-identity@1.md) · [example kits](https://github.com/docker/sandbox-kit-spec/tree/main/examples) · [community kits, v3 branch](https://github.com/docker/sbx-kits-contrib/tree/v3) · [sbx/pi on Docker Hub](https://hub.docker.com/r/sbx/pi)
- 1Password SSH agent, read 11 Dec through a fetch subagent (the older `developer.1password.com/docs/ssh/` addresses redirect here): [agent](https://www.1password.dev/ssh/agent/) · [agent config file](https://www.1password.dev/ssh/agent/config/) · [security](https://www.1password.dev/ssh/agent/security/) · [authorization](https://www.1password.dev/ssh/agent/authorization/) · [forwarding](https://www.1password.dev/ssh/agent/forwarding/) · [advanced](https://www.1password.dev/ssh/agent/advanced/) · [get started](https://www.1password.dev/ssh/get-started/) · [Git commit signing](https://www.1password.dev/ssh/git-commit-signing/)
- Hook install practice, read 11 Dec through a fetch subagent (parts of two pages through a summary): [pre-commit](https://pre-commit.com/) · [pre-commit's install code](https://github.com/pre-commit/pre-commit/blob/main/pre_commit/commands/install_uninstall.py) · [husky how-to](https://typicode.github.io/husky/how-to.html) · [husky get started](https://typicode.github.io/husky/get-started.html) · [lefthook usage](https://github.com/evilmartians/lefthook/blob/master/docs/usage.md) · [githooks](https://git-scm.com/docs/githooks) · [git-config](https://git-scm.com/docs/git-config) · [dev container reference](https://containers.dev/implementors/json_reference/)
- Pi: [repository](https://github.com/earendil-works/pi) · [isolation guide](https://github.com/earendil-works/pi/blob/main/packages/coding-agent/docs/containerization.md)
- GitHub: [adding an SSH key](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/adding-a-new-ssh-key-to-your-github-account) · [fine-grained token permissions](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens)
- GitHub, push credentials and rulesets, read 11 Dec through two fetch helpers: [personal access tokens](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/managing-your-personal-access-tokens) · [permissions for fine-grained tokens](https://docs.github.com/en/rest/authentication/permissions-required-for-fine-grained-personal-access-tokens) · [installation access tokens](https://docs.github.com/en/rest/apps/apps#create-an-installation-access-token-for-an-app) · [authenticating as an installation](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/authenticating-as-a-github-app-installation) · [choosing app permissions](https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/choosing-permissions-for-a-github-app) · [token length changelog](https://github.blog/changelog/2026-10-02-stateless-github-app-installation-tokens-rolled-out/) · [deploy keys](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/managing-deploy-keys) · [about rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets) · [creating rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/creating-rulesets-for-a-repository) · [available rules](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets) · [push trigger](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#push) · [secure use of Actions](https://docs.github.com/en/actions/reference/security/secure-use)
- GitHub, app tokens and rulesets, read 11 Dec through two more fetch helpers after "Yes, App route": [JWT for a GitHub App](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-a-json-web-token-jwt-for-a-github-app) · [generating an installation token](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/generating-an-installation-access-token-for-a-github-app) · [managing private keys](https://docs.github.com/en/apps/creating-github-apps/authenticating-with-a-github-app/managing-private-keys-for-github-apps) · [REST, repository rules](https://docs.github.com/en/rest/repos/rules) · [Dependabot with Actions](https://docs.github.com/en/code-security/dependabot/working-with-dependabot/automating-dependabot-with-github-actions) · [registering a GitHub App](https://docs.github.com/en/apps/creating-github-apps/registering-a-github-app/registering-a-github-app) · [installing your own app](https://docs.github.com/en/apps/using-github-apps/installing-your-own-github-app)
- Kit spec v3: [SPEC-v3.md](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/SPEC-v3.md) · [network-policy@2](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/network-policy@2.md) · [lifecycle@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/lifecycle@1.md) · [agent-skills@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/agent-skills@1.md) · [agent-skill@1](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/agent-skill@1.md) · [agent-context@2](https://github.com/docker/sandbox-kit-spec/blob/main/docs/spec/capabilities/com.docker.sandbox/agent-context@2.md)
- Claude Code: [sandbox environments](https://code.claude.com/docs/en/sandbox-environments) · [sandboxing](https://code.claude.com/docs/en/sandboxing) · [dev container](https://code.claude.com/docs/en/devcontainer)
- Boilerplate: [comparison](https://boilerplate.gruntwork.io/intro/boilerplate-vs-other/) · [manifest](https://boilerplate.gruntwork.io/advanced/manifest/) · [issue #218](https://github.com/gruntwork-io/boilerplate/issues/218)
- Skill scanner: [PyPI](https://pypi.org/project/cisco-ai-skill-scanner/) · [README](https://github.com/cisco-ai-defense/skill-scanner#readme) · [measured results](https://github.com/cisco-ai-defense/skill-scanner/blob/main/docs/reference/measured-results.md) · [GitHub Actions guide](https://github.com/cisco-ai-defense/skill-scanner/blob/main/docs/github-actions.md)
- Hook runners: [prek](https://github.com/j178/prek) · [lefthook](https://github.com/evilmartians/lefthook) · [Aqua registry](https://github.com/aquaproj/aqua-registry)
