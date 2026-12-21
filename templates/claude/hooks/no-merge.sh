#!/usr/bin/env bash
# ship-kit guardrail (copied from ship-kit templates, kit version 0.2.1).
# Claude Code guardrail: merging is the owner's call, and "/signoff" is the
# owner's word.
# Runs before every Bash command and GitHub tool call Claude makes in this repo.
# - Posting the sign-off word to GitHub is blocked: the approval gate treats a
#   comment of exactly "/signoff" as the owner's personal sign-off, and Claude
#   comments as the owner's GitHub account. (The gate's exact-match rule is the
#   main protection; this is a second layer, and also checks -F/--body-file files.)
# - Merging a PR (gh pr merge, or the GitHub merge API) asks for a person's
#   confirmation first instead of running silently.
# - Posting "@claude" from a session is blocked: the session comments as the
#   owner's account, so the mention would start the CI fixer, and two writers
#   would push to the same branch.
# - Writing a commit status, or editing or deleting an existing comment, is
#   blocked: the "Claude approval" status and the review comment belong to the
#   review workflow alone.
#
# Same file in every project: the owner's name comes from owner.name in
# .github/ship-kit.yml.

cfg="${CLAUDE_PROJECT_DIR:-.}/.github/ship-kit.yml"
OWNER_NAME=""
if [ -f "$cfg" ]; then
  # The "name:" line inside the top-level "owner:" block, quotes stripped.
  OWNER_NAME=$(awk '/^owner:/ { o = 1; next } /^[^ #]/ { o = 0 }
    o && /^[ ]+name:/ { sub(/^[ ]+name:[ ]*/, ""); gsub(/["\047]/, ""); sub(/[ ]+#.*$/, ""); print; exit }' "$cfg")
fi
OWNER_NAME=${OWNER_NAME:-the repo owner}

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
# A gh command (the word "gh", not "rough") or a GitHub tool call.
if printf '%s' "$input" | grep -qE '(^|[^A-Za-z0-9_]|\\[nrt])gh |mcp__github__'; then is_gh=true; else is_gh=false; fi
case "$is_gh" in
  true)
    case "$input" in *"$signoff"*) block_signoff ;; esac
    # A comment body read from a file: block if the file is just the word.
    for f in $(printf '%s' "$input" | grep -oE '(-F|--body-file)[ =]+[^ "]+' | sed -E 's/^(-F|--body-file)[ =]+//'); do
      [ -f "$f" ] && [ "$(tr -d '[:space:]' < "$f")" = "$signoff" ] && block_signoff
    done ;;
esac
case "$is_gh" in
  true)
    if printf '%s' "$input" | grep -qiE '@claude([^a-z0-9_/-]|$)' &&
       printf '%s' "$input" | grep -qE 'comment|review|issues/[0-9]+|pulls/[0-9]+|--body|-f body|body='; then
      echo "Blocked: a comment from this session that mentions @claude would start the CI fixer as if $OWNER_NAME asked. Make the change here instead, or leave the request for $OWNER_NAME." >&2
      exit 2
    fi
    if printf '%s' "$input" | grep -qE '/statuses/|create_status|create_commit_status'; then
      echo "Blocked: commit statuses (such as \"Claude approval\") are set by the review workflow only." >&2
      exit 2
    fi
    if { printf '%s' "$input" | grep -qE '(issues|pulls)/comments/[0-9]+' &&
         printf '%s' "$input" | grep -qiE -- '-X *=? *(PATCH|DELETE)|--method *=? *(PATCH|DELETE)'; } ||
       printf '%s' "$input" | grep -qE -- '--edit-last|--delete-last|update_issue_comment|delete_issue_comment'; then
      echo "Blocked: editing or deleting an existing comment (the review comment is the workflow's). Post a new comment instead." >&2
      exit 2
    fi ;;
esac
if printf '%s' "$input" | grep -qE 'gh[^"]*pr[^"]*merge|pulls/[0-9]+/merge|/merges|merge_pull_request|auto_merge'; then
  # Keep only characters that are safe inside the JSON below.
  safe_owner=$(printf '%s' "$OWNER_NAME" | tr -cd '[:alnum:] ._-')
  cat <<JSON
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"Merging a pull request needs a go-ahead from ${safe_owner:-the repo owner}."}}
JSON
fi
exit 0
