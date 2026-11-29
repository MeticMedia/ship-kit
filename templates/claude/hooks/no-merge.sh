#!/usr/bin/env bash
# ship-kit guardrail (copied from ship-kit templates, kit version 0.1.0).
# Claude Code guardrail: merging is the owner's call, and "/signoff" is the
# owner's word.
# Runs before every Bash command and GitHub tool call Claude makes in this repo.
# - Posting the sign-off word to GitHub is blocked: the approval gate treats a
#   comment of exactly "/signoff" as the owner's personal sign-off, and Claude
#   comments as the owner's GitHub account. (The gate's exact-match rule is the
#   main protection; this is a second layer, and also checks -F/--body-file files.)
# - Merging a PR (gh pr merge, or the GitHub merge API) asks for a person's
#   confirmation first instead of running silently.

# The name used in messages. Set by the installer; letters and spaces only.
OWNER_NAME="the repo owner"

input=$(cat)
# Not in GitHub Actions: CI comments post as claude[bot], which the gate never
# counts as the owner, and no CI workflow is allowed to merge. Without this, the
# gate's own verdict comment ("comment the sign-off word to clear this") would
# be blocked, and ordinary comments mentioning "merge" would stall on an ask.
[ -n "$GITHUB_ACTIONS" ] && exit 0
signoff="/sign""off"
block_signoff() {
  echo "Blocked: only $OWNER_NAME posts the sign-off comment. Ask them to sign off on GitHub." >&2
  exit 2
}
case "$input" in
  *gh\ *|*mcp__github__*)
    case "$input" in *"$signoff"*) block_signoff ;; esac
    # A comment body read from a file: block if the file is just the word.
    for f in $(printf '%s' "$input" | grep -oE '(-F|--body-file)[ =]+[^ "]+' | sed -E 's/^(-F|--body-file)[ =]+//'); do
      [ -f "$f" ] && [ "$(tr -d '[:space:]' < "$f")" = "$signoff" ] && block_signoff
    done ;;
esac
if printf '%s' "$input" | grep -qE 'gh[^"]*pr[^"]*merge|pulls/[0-9]+/merge|/merges|merge_pull_request|auto_merge'; then
  # Keep only characters that are safe inside the JSON below.
  safe_owner=$(printf '%s' "$OWNER_NAME" | tr -cd '[:alnum:] ._-')
  cat <<JSON
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"Merging a pull request needs a go-ahead from ${safe_owner:-the repo owner}."}}
JSON
fi
exit 0
