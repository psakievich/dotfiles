#!/bin/bash
# Test the make skills/unskills targets (GNU stow) against a fake skills repo
# and fake targets. Touches nothing outside a temp dir. Needs stow on PATH.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d)
T=$(cd "$T" && pwd -P)
trap 'rm -rf "$T"' EXIT

pass() { echo "  PASS: $1"; }
fail() { echo "  FAIL: $1"; exit 1; }
# resolve a link in a target to its absolute destination
dest() { (cd "$1" && pwd -P); }

mkdir -p "$T/src/alpha" "$T/src/beta" "$T/src/.git" "$T/claude/other" "$T/codex"
touch "$T/src/alpha/SKILL.md" "$T/src/beta/SKILL.md" "$T/src/README.md"
run() { make -s -C "$DOTFILES" DOT_ENV=/nonexistent SKILLS_DIR="$T/src/" SKILLS_TARGETS="$T/claude $T/codex" "$@"; }

run skills
[ -L "$T/claude/alpha" ] && [ "$(dest "$T/claude/alpha")" = "$T/src/alpha" ] && pass "links into first target" || fail "claude/alpha"
[ -L "$T/codex/beta" ] && [ "$(dest "$T/codex/beta")" = "$T/src/beta" ] && pass "links into second target" || fail "codex/beta"
[ ! -e "$T/codex/README.md" ] && [ ! -e "$T/codex/.git" ] && pass "skips README and .git" || fail "repo files linked"
[ -d "$T/claude/other" ] && [ ! -L "$T/claude/other" ] && pass "leaves other skills alone" || fail "claude/other"

run skills && pass "rerun succeeds" || fail "rerun"

rm -r "$T/src/alpha"
run skills
[ ! -L "$T/claude/alpha" ] && [ ! -L "$T/codex/alpha" ] && pass "drops links to removed skills" || fail "stale alpha link"

mkdir "$T/src/gamma" && touch "$T/src/gamma/SKILL.md"
ln -s /elsewhere "$T/codex/gamma"
if run skills 2>/dev/null; then fail "foreign link did not conflict"; fi
[ "$(readlink "$T/codex/gamma")" = /elsewhere ] && pass "aborts on a foreign link" || fail "foreign link replaced"
rm "$T/codex/gamma"

run unskills
[ ! -L "$T/claude/beta" ] && [ ! -L "$T/codex/beta" ] && pass "unskills removes our links" || fail "beta still linked"
[ -d "$T/claude/other" ] && pass "unskills keeps everything else" || fail "unskills removed too much"
