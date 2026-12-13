# Security model

[Overview](../README.md) · [Architecture](architecture.md) · [Verification](verification.md)

Treat the coding agent and every fetched branch as untrusted. The owner
controls the host checkout, signing agent, GitHub credentials and repository
settings. The generated README contains the setup procedure.

| Boundary | What it provides | What remains the owner's responsibility |
| --- | --- | --- |
| [Clone mode](https://docs.docker.com/ai/sandboxes/usage/) | Agent edits stay in a separate clone. | The host folder is mounted read-only at `/run/sandbox/source`. Keep secrets, ignored files with credentials and private work outside it. |
| [SSH forwarding](https://docs.docker.com/ai/sandboxes/configuration/settings/) | The agent can request signatures while the private key stays on the host. | Use a dedicated key registered only for signing. Check the forwarded identity before starting work. A signature proves key use, not approval of the change. |
| Publication | The kit requests no GitHub token. | Check stored secrets, credential helpers, remote URLs and SSH keys. Any usable credential can undermine owner-only publication. |
| Network | The project kit adds OSV access to Docker's default policy. | This is not an egress block. Image builds run on the host outside the sandbox proxy. |
| Local checks | The hook catches common problems early. | A sandbox can change or bypass its hook. Review outgoing history from a trusted checkout before pushing. |
| GitHub | CI checks the proposed change and audits history. | Import the ruleset and verify enforcement. CI starts after publication and cannot undo disclosure. |

Review changes to kits, scripts, Makefiles and workflows especially carefully.
They determine what runs on the host or in CI. Pinned downloads reduce
supply-chain risk. The scanner's Python dependencies are resolved with a
seven-day cutoff and are not a fully locked environment.

See [reporting instructions](../SECURITY.md) for suspected vulnerabilities.
