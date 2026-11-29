# smor/.github

The shared way of working for smor's repositories (507, verb-nurbs-ts, collective-intelligence and
the next ones), written once.

| File | What it does | Applies how |
|---|---|---|
| `.github/ISSUE_TEMPLATE/` | Issue forms: Bug, Change, Request from another project | GitHub uses them in every repository of smor's that has no `.github/ISSUE_TEMPLATE/` of its own |
| `.github/pull_request_template.md` | The PR body: Fixes, Changes, Tests, Migration, Not in the repo | Same: every repository without its own template |
| `AGENTS.md` | The shared rules for agents and people | `scripts/adopt.sh` copies its marked block into each repository's `AGENTS.md` |
| `labels.json` | The label set, with `ready-for-agent`, `needs-author`, `blocked`, `request` | `scripts/adopt.sh` creates or updates them (GitHub doesn't share labels between repositories) |
| `templates/` | `AGENTS.md` and `CLAUDE.md` for a repository that has none | `scripts/adopt.sh` |
| `examples/507.AGENTS.md` | The template filled in for 507 | A model to copy |

The rules come from what worked on 507 between 2026-11-22 and 2026-11-29: the line, the ledger
derived from git, the `Tested-*` trailers, the sentinels, and the issues and PRs #13 to #35.

## Adopting it in a repository

```
git clone https://github.com/smor/.github ~/dev/smor-github
cd ~/dev/<repo> && git switch -c agents-md
~/dev/smor-github/scripts/adopt.sh .     # labels on GitHub, AGENTS.md and CLAUDE.md here
git diff                                 # fill in the repository's own sections, then commit
```

Run it again after the shared rules change: it only rewrites the marked block, and only adds or
updates labels, never deletes one.

## What lives elsewhere
- **smor/workbench** holds the code that runs work: the line, lanes, governor, commit and land, the
  night jobs, sentinels and the dispatcher. Its trailers and label names are the ones in
  `AGENTS.md` here. `adopt.sh` only syncs conventions; it may become a `wb adopt` command later.
- GitHub does not apply `AGENTS.md` across repositories (only the issue forms and PR template), so
  each repository keeps its own copy, synced by `adopt.sh`.

## Notes
- This repository must stay **public** for GitHub to apply its issue forms and PR template to the
  other repositories, including the private ones.
- A repository that has its own `.github/ISSUE_TEMPLATE/` folder uses only its own forms.
- Issue forms don't apply to issues created through the API. Agents follow the same headings
  (`AGENTS.md`, "Issues").
