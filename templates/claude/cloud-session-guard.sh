#!/usr/bin/env bash
# ship-kit guardrail for Claude Code cloud sessions that hold several repos.
#
# Claude Code loads a repo's .claude/settings.json hooks only when the session
# is started inside that repo. A cloud session with several repos starts in the
# folder above them, so the repos' own guardrails (no push to main, merge asks
# first, no fake sign-off) never run. This user-level hook fills the gap: before
# each Bash command it finds the repos the command touches (the current folder,
# plus any `cd DIR` or `git -C DIR` in the command) and runs each repo's own
# .claude/hooks/*.sh guardrails as if the session had been started there.
# Repos without the kit's hooks are left alone.
#
# Only repos you own are trusted: a repo's hooks run only when its "origin"
# remote is on github.com under one of TRUSTED_OWNERS. Without this, any repo
# cloned into the session with files of these names would get to run code,
# skipping the trust prompt Claude Code shows for a project's own hooks.
# With TRUSTED_OWNERS left empty, no repo's hooks run.
#
# This is a guardrail against mistakes, not a lock: it reads the command text
# before it runs, so it can be sidestepped on purpose.
#
# Installed by the cloud environment's setup script (or by hand, for local
# sessions started in a folder above your repos) into ~/.claude/hooks/ and
# registered in ~/.claude/settings.json as `bash ~/.claude/hooks/...` (see
# the kit README, "Sessions that hold several repos").

# GitHub owners (users or organizations) whose repos' hooks may run, separated
# by spaces. Set by the installer.
TRUSTED_OWNERS="{{GITHUB_OWNER}}"

input=$(cat)

dirs=$(INPUT="$input" python3 -c '
import json, os, shlex
data = json.loads(os.environ.get("INPUT") or "{}")
cmd = data.get("tool_input", {}).get("command", "")
cwd = data.get("cwd") or os.getcwd()
seen = [cwd]
try:
    lex = shlex.shlex(cmd, posix=True, punctuation_chars=True)
    lex.whitespace_split = True
    toks = list(lex)
except ValueError:
    toks = cmd.split()
here = cwd
for i, t in enumerate(toks[:-1]):
    nxt = toks[i + 1]
    if t == "cd" or (t == "-C" and i > 0 and toks[i - 1] == "git"):
        d = os.path.normpath(os.path.join(here, os.path.expanduser(nxt)))
        if t == "cd":
            here = d
        seen.append(d)
print("\n".join(dict.fromkeys(seen)))
')

status=0
out=""
while IFS= read -r d; do
  [ -d "$d" ] || continue
  top=$(git -C "$d" rev-parse --show-toplevel 2>/dev/null) || continue
  origin=$(git -C "$top" remote get-url origin 2>/dev/null) || continue
  trusted=false
  for o in $TRUSTED_OWNERS; do
    case "$o" in *[!A-Za-z0-9-]*) continue ;; esac
    if printf '%s\n' "$origin" | grep -qiE "^(https://([^/@]+@)?github\.com/|git@github\.com:|ssh://git@github\.com/)$o/"; then trusted=true; fi
  done
  [ "$trusted" = true ] || continue
  for hook in no-push-to-main.sh no-merge.sh; do
    h="$top/.claude/hooks/$hook"
    [ -f "$h" ] || continue
    res=$(cd "$top" && printf '%s' "$input" | CLAUDE_PROJECT_DIR="$top" bash "$h")
    rc=$?
    if [ "$rc" -eq 2 ]; then
      status=2
    elif [ -n "$res" ]; then
      # Keep the strictest answer: one repo's "ask" must not be hidden behind
      # another repo's output.
      if [ -z "$out" ] || { printf '%s' "$res" | grep -q '"ask"' && ! printf '%s' "$out" | grep -q '"ask"'; }; then
        out="$res"
      fi
    fi
  done
done <<< "$dirs"

[ "$status" -eq 2 ] && exit 2
[ -n "$out" ] && printf '%s\n' "$out"
exit 0
