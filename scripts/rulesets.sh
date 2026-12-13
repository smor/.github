#!/usr/bin/env bash
# Show, then apply, the "main moves only by pull request" ruleset on one of smor's repositories.
#
#   scripts/rulesets.sh smor/<repo>            what is there now, and what would be applied (changes nothing)
#   scripts/rulesets.sh smor/<repo> --apply    create or update it
#
# The ruleset is rulesets/<repo>.json when it exists, else rulesets/main.json. No bypass: the owner goes through
# a PR like everyone else. Merge, squash and rebase are allowed (workbench's landing PRs merge by rebase). No
# required status check is added here; a repository's own checks (verb-nurbs-ts's CI) live in its own ruleset and
# are left alone. --apply also turns on "Allow auto-merge", which workbench's landing PRs use.
# Needs `gh` signed in as an admin of the repository.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
repo="${1:?usage: rulesets.sh smor/<repo> [--apply]}"
apply="${2:-}"
file="$here/rulesets/${repo#*/}.json"
[ -f "$file" ] || file="$here/rulesets/main.json"
name="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["name"])' "$file")"

echo "rulesets on $repo now:"
gh api "repos/$repo/rulesets" --jq '.[] | "  \(.id)  \(.name)  (\(.enforcement))"'
id="$(gh api "repos/$repo/rulesets" --jq ".[] | select(.name == \"$name\") | .id")"

if [ -n "$(gh api "repos/$repo/rulesets" --jq ".[] | select(.name != \"$name\") | .id")" ]; then
  echo "note: $repo has other rulesets; they stay as they are (GitHub applies every active ruleset)."
fi
echo "to apply: $(basename "$file") ($name)"
if [ "$apply" != "--apply" ]; then echo "dry run: add --apply to apply it"; exit 0; fi

gh api -X PATCH "repos/$repo" -F allow_auto_merge=true --jq '"auto-merge allowed: \(.allow_auto_merge)"'
if [ -n "$id" ]; then
  gh api -X PUT "repos/$repo/rulesets/$id" --input "$file" --jq '"updated \(.id) \(.name)"'
else
  gh api -X POST "repos/$repo/rulesets" --input "$file" --jq '"created \(.id) \(.name)"'
fi
