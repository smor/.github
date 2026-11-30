#!/usr/bin/env bash
# Bring one repository in line with smor/.github.
#
#   scripts/adopt.sh <path to a local checkout> [--labels-only | --agents-only]
#
# 1. Labels: creates or updates every label in labels.json on the checkout's GitHub repository
#    (needs `gh` signed in). Other labels are left alone: nothing is deleted.
# 2. AGENTS.md: writes the shared block of this repository's AGENTS.md into the checkout's AGENTS.md,
#    between the `smor/.github:shared` markers. A checkout with no AGENTS.md gets templates/AGENTS.md,
#    and a CLAUDE.md that imports it when it has none. Nothing is committed: review the diff, then
#    commit it on a branch.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:?usage: adopt.sh <checkout> [--labels-only|--agents-only]}"
mode="${2:-all}"
target="$(cd "$target" && pwd)"

start='<!-- smor/.github:shared:start -->'
end='<!-- smor/.github:shared:end -->'

labels() {
  local repo
  repo="$(cd "$target" && gh repo view --json nameWithOwner -q .nameWithOwner)"
  echo "labels on $repo"
  python3 -c 'import json,sys; [print(l["name"], l["color"], l["description"], sep="\t") for l in json.load(open(sys.argv[1]))]' \
    "$here/labels.json" |
  while IFS=$'\t' read -r name color desc; do
    gh label create "$name" --repo "$repo" --color "$color" --description "$desc" --force >/dev/null
    echo "  $name"
  done
}

agents() {
  local file="$target/AGENTS.md"
  if [ ! -f "$file" ]; then
    cp "$here/templates/AGENTS.md" "$file"
    echo "created AGENTS.md from the template: fill in its own sections"
  fi
  if [ ! -f "$target/CLAUDE.md" ]; then
    cp "$here/templates/CLAUDE.md" "$target/CLAUDE.md"
    echo "created CLAUDE.md (imports AGENTS.md)"
  elif ! grep -q '^@AGENTS.md' "$target/CLAUDE.md"; then
    echo "note: CLAUDE.md exists and doesn't import AGENTS.md; add a line '@AGENTS.md' at its top"
  fi
  grep -qF "$start" "$file" && grep -qF "$end" "$file" || {
    echo "AGENTS.md has no shared block; add these two lines where it belongs, then run again:" >&2
    printf '  %s\n  %s\n' "$start" "$end" >&2
    exit 1
  }
  python3 - "$here/AGENTS.md" "$file" "$start" "$end" <<'PY'
import sys
src, dst, start, end = sys.argv[1:]
def split(text):
    a = text.index(start); b = text.index(end, a)
    return text[:a], text[a:b + len(end)], text[b + len(end):]
_, block, _ = split(open(src, encoding="utf-8").read())
head, old, tail = split(open(dst, encoding="utf-8").read())
if old == block:
    print("AGENTS.md: shared block already current")
else:
    open(dst, "w", encoding="utf-8").write(head + block + tail)
    print("AGENTS.md: shared block updated")
PY
}

case "$mode" in
  --labels-only) labels ;;
  --agents-only) agents ;;
  all) labels; agents ;;
  *) echo "unknown option $mode" >&2; exit 2 ;;
esac
