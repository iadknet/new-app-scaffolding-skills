# Releasing

Copier updates use stable SemVer tags. The first template release is
`v0.2.0`. Substitute the intended version throughout.

## Prepare on a branch

Start with an up-to-date `main` and all tags. Complete the
[release verification](docs/verification.md#before-a-release) first.

```sh
git switch main
git pull --ff-only origin main
git fetch origin --tags
git switch -c release/v0.2.0
make changelog VERSION=v0.2.0
git add CHANGELOG.md
git commit -m 'chore: prepare v0.2.0'
git push -u origin release/v0.2.0
gh pr create --base main --fill
```

Review the generated section. It must list every non-merge commit since the
previous tag exactly once. If main advances, regenerate the section on the
new base. Merge using **rebase and merge** so the final commit changes only
`CHANGELOG.md` and keeps the exact subject above.

## Tag the reviewed commit

Wait for CI on main. Use a clean checkout, then run the commands below in
order. Stop if any command fails.

```sh
git switch main
git fetch origin --tags
git merge --ff-only origin/main
make release-check VERSION=v0.2.0
git tag -a v0.2.0 -m 'v0.2.0'
git push origin refs/tags/v0.2.0
```

The release check validates the commit, changelog, local match with the
fetched `origin/main` and test suite. Wait for the tag workflow to pass
before running `gh release create v0.2.0 --generate-notes --verify-tag`.
After the first release, switch the README quickstart to the default tag.
