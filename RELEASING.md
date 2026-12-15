# Releasing

Copier reads Git tags, so a release is a SemVer tag on `main`. Substitute the
intended version.

CI cannot run Docker Sandboxes. If the release changes the sandbox commands,
the kit or the review script, do the
[live check](docs/verification.md#before-a-release) first.

```sh
git fetch origin
gh run list --commit "$(git rev-parse origin/main)"
gh release create v0.2.0 --target "$(git rev-parse origin/main)" --generate-notes
```

Create the release only when the listed CI run passed. A published tag is
permanent: the repository blocks moving or deleting `v*` tags, and projects
record the tag they were generated from.
