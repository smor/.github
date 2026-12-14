# smor/.github

The shared way of working for smor's repositories (507, nurbs-ts, collective-intelligence and
the next ones), written once.

| File | What it does | Applies how |
|---|---|---|
| `.github/ISSUE_TEMPLATE/` | Issue forms: Bug, Change, Request from another project | GitHub uses them in every repository of smor's that has no `.github/ISSUE_TEMPLATE/` of its own |
| `.github/pull_request_template.md` | The PR body: Fixes, Changes, Tests, Migration, Not in the repo | Same: every repository without its own template |
| `AGENTS.md` | The shared rules for agents and people | `scripts/adopt.sh` copies its marked block into each repository's `AGENTS.md` |
| `labels.json` | The label set, with `ready-for-agent`, `needs-author`, `blocked`, `request`, and `research`, `inspiration`, `experiment`, `parked`, which never mean "build it" | `scripts/adopt.sh` creates or updates them (GitHub doesn't share labels between repositories) |
| `hooks/` | Git hooks: `commit-msg` (a commit names its issue or job), `pre-push` (nothing pushed to main) | `scripts/adopt.sh` copies them to `.githooks/smor/` and sets `core.hooksPath` |
| `templates/claude-settings.json` | Claude Code deny rules that stop an agent bypassing the hooks or loosening its own rules | `scripts/adopt.sh` merges them into `.claude/settings.json` (adds, never removes) |
| `rulesets/main.json` | The GitHub ruleset "main moves only by pull request", no bypass | `scripts/rulesets.sh smor/<repo> --apply` |
| `templates/` | `AGENTS.md` and `CLAUDE.md` for a repository that has none | `scripts/adopt.sh` |
| `examples/507.AGENTS.md` | The template filled in for 507 | A model to copy |

The rules come from what worked on 507 between 2026-11-22 and 2026-11-29: the line, the ledger
derived from git, the `Tested-*` trailers, the sentinels, and the issues and PRs #13 to #35.

## Adopting it in a repository

```
git clone https://github.com/smor/.github ~/dev/smor-github
cd ~/dev/<repo> && git switch -c agents-md
~/dev/smor-github/scripts/adopt.sh .     # labels on GitHub; AGENTS.md, CLAUDE.md, .githooks and .claude/settings.json here
git diff                                 # fill in the repository's own sections, then commit
```

Run it again after the shared rules change: it only rewrites the marked block, and only adds or
updates labels, never deletes one.

## Rules that are enforced

AGENTS.md says why; these make the important rules hold even when nobody remembers them (AGENTS.md,
"What holds these rules"):

| Rule | Held by |
|---|---|
| Nothing reaches main without a PR, for everyone | the ruleset on GitHub; `pre-push` locally |
| Every commit names an issue or a job | `commit-msg` |
| An agent can't skip the hooks, force-push, merge a PR or edit the rules | `.claude/settings.json` deny rules |
| A session doesn't write to another repository's checkout (507 and the kernel) | 507's `.claude/settings.json`; the guard in smor/dotfiles |

Apply the ruleset to a repository (it shows first, then applies with `--apply`):

```
~/dev/smor-github/scripts/rulesets.sh smor/<repo>
~/dev/smor-github/scripts/rulesets.sh smor/<repo> --apply
```

The owner reverts any of it the same way it came: by a PR here, then `adopt.sh` again.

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
