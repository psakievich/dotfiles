#!/bin/bash
# Test bin/link-skills and the make skills/unskills targets against a fake
# skills repo and fake targets. Touches nothing outside a temp dir.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")/.." && pwd)"
T=$(mktemp -d)
T=$(cd "$T" && pwd -P)
trap 'rm -rf "$T"' EXIT

pass() { echo "  PASS: $1"; }
fail() { echo "  FAIL: $1"; exit 1; }

mkdir -p "$T/src/alpha" "$T/src/beta" "$T/src/notaskill" "$T/claude/other" "$T/codex"
touch "$T/src/alpha/SKILL.md" "$T/src/beta/SKILL.md"
mkdir "$T/claude/beta"   # a real directory in the way
run() { make -s -C "$DOTFILES" SKILLS_DIR="$T/src" SKILLS_TARGETS="$T/claude $T/codex" "$@"; }

run skills >/dev/null 2>&1
[ "$(readlink "$T/claude/alpha")" = "$T/src/alpha" ] && pass "links into first target" || fail "claude/alpha"
[ "$(readlink "$T/codex/beta")" = "$T/src/beta" ] && pass "links into second target" || fail "codex/beta"
[ ! -e "$T/codex/notaskill" ] && pass "ignores dirs without SKILL.md" || fail "notaskill linked"
[ -d "$T/claude/beta" ] && [ ! -L "$T/claude/beta" ] && pass "leaves real dirs alone" || fail "claude/beta replaced"
[ -d "$T/claude/other" ] && pass "leaves other skills alone" || fail "claude/other"

[ -z "$(run skills 2>/dev/null)" ] && pass "rerun is a no-op" || fail "rerun changed something"

rm -r "$T/src/alpha"
run skills >/dev/null 2>&1
[ ! -L "$T/claude/alpha" ] && [ ! -L "$T/codex/alpha" ] && pass "prunes links to removed skills" || fail "stale alpha link"

ln -s "$T/elsewhere" "$T/codex/foreign"
run unskills >/dev/null
[ ! -L "$T/codex/beta" ] && pass "unskills removes our links" || fail "codex/beta still linked"
[ -L "$T/codex/foreign" ] && [ -d "$T/claude/beta" ] && pass "unskills keeps everything else" || fail "unskills removed too much"
