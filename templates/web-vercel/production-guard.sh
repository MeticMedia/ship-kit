#!/usr/bin/env bash
# ship-kit guardrail (copied from ship-kit templates, kit version 0.2.0).
# Vercel "Ignored Build Step": only build production from merged pull requests.
#
# Wired up in vercel.json as  "ignoreCommand": "bash scripts/production-guard.sh"
# Vercel runs it before each Git-triggered build. Exit 0 = skip the build,
# exit 1 = build. Previews always build.
#
# A production build goes ahead only when the commit was made by GitHub itself,
# which is what happens when a pull request is merged on github.com with
# "Create a merge commit" or "Squash and merge". A commit pushed straight to the
# production branch from a laptop or a Claude session is skipped: it shows as
# "Canceled" in Vercel and the live site stays as it was. The next merged pull
# request deploys it.
#
# Turn OFF "Allow rebase merging" in the repo's settings: a rebase merge records
# the person who merged as the committer (tested), so it would be skipped too.
#
# This is a guardrail against mistakes, not a lock: anyone can set a commit's
# committer to GitHub's address on their own computer.
#
# Known gap: a file edited and committed in the github.com editor straight to
# the production branch is also made by GitHub, so it still deploys. The
# direct-push alert (ship-push-alert.yml) flags those.
#
# Emergency: to deploy a commit that skipped, set the Vercel environment
# variable SHIP_ALLOW_UNREVIEWED_DEPLOY=1 (Production), redeploy, then remove
# it. Instant Rollback and Promote don't build, so this never blocks them.

PRODUCTION_BRANCH="${SHIP_PRODUCTION_BRANCH:-main}"

if [ -n "$VERCEL_ENV" ]; then
  [ "$VERCEL_ENV" = "production" ] || { echo "Preview build: go ahead."; exit 1; }
elif [ "${VERCEL_GIT_COMMIT_REF:-}" != "$PRODUCTION_BRANCH" ]; then
  echo "Not the production branch: go ahead."; exit 1
fi

if [ "${SHIP_ALLOW_UNREVIEWED_DEPLOY:-}" = "1" ]; then
  echo "SHIP_ALLOW_UNREVIEWED_DEPLOY=1 is set: building without the merged-PR check. Remove it when done."
  exit 1
fi

committer=$(git log -1 --format='%ce' 2>/dev/null)
if [ -z "$committer" ]; then
  # No git history to look at: don't hold up production on a missing clone.
  echo "Couldn't read the commit; building anyway."
  exit 1
fi

if [ "$committer" = "noreply@github.com" ]; then
  echo "Commit came from GitHub (a merged pull request): building production."
  exit 1
fi

sha=$(git rev-parse --short HEAD 2>/dev/null)
echo "Skipping production build: commit $sha was pushed straight to $PRODUCTION_BRANCH, not merged from a pull request."
echo "Open a pull request instead. In an emergency, see the note at the top of scripts/production-guard.sh."
exit 0
