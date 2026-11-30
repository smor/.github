#!/usr/bin/env bash
# Bring one repository in line with smor/.github.
#
#   scripts/adopt.sh <path to a local checkout> [--labels-only | --agents-only | --hooks-only | --claude-only]
#
# 1. Labels: creates or updates every label in labels.json on the checkout's GitHub repository
#    (needs `gh` signed in). Other labels are left alone: nothing is deleted.
# 2. AGENTS.md: writes the shared block of this repository's AGENTS.md into the checkout's AGENTS.md,
#    between the `smor/.github:shared` markers. A checkout with no AGENTS.md gets templates/AGENTS.md,
#    and a CLAUDE.md that imports it when it has none. Nothing is committed: review the diff, then
#    commit it on a branch.
# 3. Git hooks: copies hooks/ to the checkout's .githooks/smor/ (always overwritten), adds .githooks/commit-msg and
#    .githooks/pre-push that call them when the checkout has none, and sets core.hooksPath to .githooks here.
#    A repository's own hook that doesn't call the shared one yet is reported, not rewritten.
# 4. Claude Code: merges templates/claude-settings.json into the checkout's .claude/settings.json: every deny rule
#    is added (none removed) and the SessionStart hook that sets core.hooksPath is added once.
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:?usage: adopt.sh <checkout> [--labels-only|--agents-only|--hooks-only|--claude-only]}"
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

githooks() {
  local dir="$target/.githooks"
  mkdir -p "$dir/smor"
  cp "$here/hooks/commit-msg" "$here/hooks/pre-push" "$dir/smor/"
  chmod +x "$dir/smor/"*
  echo ".githooks/smor: shared hooks copied"
  for h in commit-msg pre-push; do
    if [ ! -f "$dir/$h" ]; then
      cp "$here/templates/githooks/$h" "$dir/$h"; chmod +x "$dir/$h"
      echo ".githooks/$h: created (calls the shared one)"
    elif ! grep -q "smor/$h" "$dir/$h"; then
      echo "note: .githooks/$h is the repository's own and doesn't call smor/$h; add at its top:" >&2
      sed -n '3,$p' "$here/templates/githooks/$h" | sed 's/^/  /' >&2
    fi
  done
  git -C "$target" config core.hooksPath .githooks
  echo "core.hooksPath = .githooks (this checkout and its worktrees)"
  local own
  own="$(find "$(git -C "$target" rev-parse --git-common-dir)/hooks" -type f ! -name '*.sample' 2>/dev/null || true)"
  [ -z "$own" ] || { echo "note: these hooks in .git/hooks no longer run (core.hooksPath wins); move what you need into .githooks:" >&2; echo "$own" | sed 's/^/  /' >&2; }
}

claude() {
  mkdir -p "$target/.claude"
  python3 - "$here/templates/claude-settings.json" "$target/.claude/settings.json" <<'PY2'
import json, os, sys
src, dst = sys.argv[1:]
base = json.load(open(src, encoding="utf-8"))
cur = json.load(open(dst, encoding="utf-8")) if os.path.exists(dst) else {}
deny = cur.setdefault("permissions", {}).setdefault("deny", [])
added = [r for r in base["permissions"]["deny"] if r not in deny]
deny.extend(added)
hook = base["hooks"]["SessionStart"][0]
starts = cur.setdefault("hooks", {}).setdefault("SessionStart", [])
cmd = hook["hooks"][0]["command"]
has = any(h.get("command") == cmd for e in starts for h in e.get("hooks", []))
if not has:
    starts.insert(0, hook)
open(dst, "w", encoding="utf-8").write(json.dumps(cur, indent=2, ensure_ascii=False) + "\n")
print(f".claude/settings.json: {len(added)} deny rule(s) added" + ("" if has else ", SessionStart hook added"))
PY2
}

case "$mode" in
  --labels-only) labels ;;
  --agents-only) agents ;;
  --hooks-only) githooks ;;
  --claude-only) claude ;;
  all) labels; agents; githooks; claude ;;
  *) echo "unknown option $mode" >&2; exit 2 ;;
esac
