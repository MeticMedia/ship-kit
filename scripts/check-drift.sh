#!/usr/bin/env bash
# ship-kit: check that a project's kit-owned files match the kit's templates.
#
#   bash <path to ship-kit checkout>/scripts/check-drift.sh [project dir]
#
# Run it with the kit checked out at the channel the project follows (git
# checkout v1). Kit-owned files are byte-identical in every project: settings
# live in .github/ship-kit.yml, never in these files. Prints one line per file
# and exits 1 if anything differs or a required file is missing.
set -u
kit=$(cd "$(dirname "$0")/.." && pwd)
proj=$(cd "${1:-.}" && pwd)
t="$kit/templates"
bad=0
check() { # template, project path, required|optional
  local src="$t/$1" dst="$proj/$2"
  if [ ! -f "$dst" ]; then
    if [ "$3" = required ]; then echo "MISSING   $2"; bad=1; else echo "not used  $2"; fi
  elif cmp -s "$src" "$dst"; then echo "same      $2"
  # The one allowed setting inside a kit file: the protected branch name.
  elif diff -q <(grep -v '^PROTECTED_BRANCH=' "$src") <(grep -v '^PROTECTED_BRANCH=' "$dst") > /dev/null; then
    echo "same      $2 (own PROTECTED_BRANCH)"
  else echo "DIFFERS   $2"; bad=1; fi
}
check claude/hooks/no-push-to-main.sh .claude/hooks/no-push-to-main.sh required
check claude/hooks/no-merge.sh        .claude/hooks/no-merge.sh        required
# Hooks: the file can hold other things too (the project's own hooks and
# permissions), so check only that the kit's hook commands are registered.
if [ ! -f "$proj/.claude/settings.json" ]; then echo "MISSING   .claude/settings.json"; bad=1
else
  for h in no-push-to-main.sh no-merge.sh; do
    if jq -e --arg h "$h" '[.hooks.PreToolUse[]?.hooks[]?.command] | map(select(contains($h))) | length > 0' \
         "$proj/.claude/settings.json" > /dev/null 2>&1; then echo "same      .claude/settings.json registers $h"
    else echo "MISSING   .claude/settings.json doesn't register $h"; bad=1; fi
  done
fi
check claude/commands/ship.md         .claude/commands/ship.md         required
check claude/commands/review-response.md .claude/commands/review-response.md required
check claude/scripts/review-status.sh .claude/scripts/review-status.sh required
for w in review fixer release; do check "workflows/ship-$w.yml" ".github/workflows/ship-$w.yml" required; done
for w in smoke push-alert triage scheduled-smoke; do check "workflows/ship-$w.yml" ".github/workflows/ship-$w.yml" optional; done
if grep -q '^profile: *web-vercel' "$proj/.github/ship-kit.yml" 2>/dev/null; then
  check web-vercel/production-guard.sh scripts/production-guard.sh required
fi
# Settings that used to live elsewhere.
if grep -qE '^ +node_version:' "$proj/.github/ship-kit.yml" 2>/dev/null; then
  echo "OLD       .github/ship-kit.yml sets node_version: move it to engines.node in package.json"; bad=1
fi
if [ -f "$proj/package.json" ] && ! jq -e '.engines.node' "$proj/package.json" > /dev/null 2>&1; then
  echo "MISSING   engines.node in package.json (the project's one Node version)"; bad=1
fi
exit $bad
