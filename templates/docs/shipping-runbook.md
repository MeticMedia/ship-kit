# Shipping {{PROJECT_NAME}}: the one-page runbook

How a change gets from your laptop to production, and what to do when something goes wrong.

<!-- Installer: fill in every {{...}}, delete the sections that don't apply to
     this project's profile, and delete this note. -->

## The loop at a glance

```
 You + Claude Code          GitHub (on every PR)                    {{DEPLOY_PLATFORM}} / GitHub
 ────────────────          ─────────────────────                   ────────────────
 /ship  ──► PR opened ──►  Checks: {{CHECK_NAME}}                   Preview deploy
                           Claude review: 🔴 / 🟡 / ⚪ findings      (link on the PR)
                             ...ending in APPROVE or BLOCK
                           Smoke tests on the preview deploy
                           @claude fixer when you ask
          you merge  ──────────────────────────────────────────►  Production deploy
                                                                   ──► Release tag + notes
```

{{GATES_NOTE — pick one:
"All gates are **advisory** (GitHub Free has no branch protection on private repos): you can merge past them, so read the verdict before you click merge."
or "**Claude approval** is a required check: a BLOCK stops the merge."}}
A BLOCK shows as a red ✗ on **Claude approval** in the merge box, and turns green once a
`/signoff` or `/recheck` gets an APPROVE.

## Day to day

1. **Ship it.** In Claude Code, finish the work and type `/ship`. It makes a branch if
   needed, runs the checks, self-reviews, pushes, and opens the PR.
   (Claude can't push straight to `main` in this repo; a hook blocks it.)
2. **Read the PR**, in about two minutes:
   - **Checks** green? If red, comment `@claude fix the failing check`.
   - **Claude review**: one comment, updated in place on every push, plus inline
     comments on the lines it flags. It appears a few minutes after you push, once the
     checks finish. Fix every 🔴. 🟡 is your call. ⚪ is optional.
     To have Claude fix one, reply on that inline comment with `@claude please fix this`.
   - The review ends with **Claude approval: APPROVE or BLOCK**. If BLOCK, it lists why.
     For sign-off items ({{SIGNOFF_ITEMS}}, changes to the shipping system itself),
     comment `/signoff` once you're satisfied and it re-checks.
     The comment must be just that word, nothing else (pressing Enter after it is fine);
     Claude is also blocked from posting it. A sign-off covers the code as it was when you
     posted it: if anything is pushed afterwards, sign off again. To re-judge without
     signing off (say, after re-running a flaky check or editing the PR description),
     comment `/recheck`, or just tell Claude "recheck PR N". Unlike `/signoff`, Claude is
     allowed to post it.
   - **Smoke test (preview)** green? It opens the key pages on the preview deploy in a
     real browser. If red, the failing page is named in the check's log, and a report
     is attached to the run.
   - **Preview link**: click through the change on a real deploy.
3. **Merge.** Merging is your call: Claude will always ask before merging a PR.
   {{PRE_MERGE_STEPS — e.g. "If the PR adds a database migration, apply it before merging, so the new code never runs against an old schema." Delete if none.}}
   {{DEPLOY_PLATFORM}} deploys to production within a few minutes.
4. **Smoke test (production)** runs the same checks against the live site,
   {{PRODUCTION_URL}}. If it fails, it opens a GitHub issue assigned to you (so you get an
   email). If customers are affected, roll back (below).
5. **Release notes** appear on the [Releases page]({{REPO_URL}}/releases), tagged
   `vYYYY.MM.DD`, with a plain-English summary at the top.

## When something breaks in production

1. **Roll back first, debug second.** {{ROLLBACK_STEPS — for Vercel: "Vercel dashboard → <project> → Deployments → the last good production deployment → **Instant Rollback**. Takes seconds and needs no code. The release tags tell you which deployment matches which version."}}
2. Ask Claude to find and fix the cause on a branch, then `/ship` it like any other change.
3. **After merging the fix, put it live yourself.** {{UNDO_ROLLBACK_STEPS — for Vercel: "While a rollback is in place, Vercel builds new production deploys but does *not* make them live. In Vercel → Deployments, click **Undo Rollback** (or open the fix's deployment and choose **Promote**)."}}
4. Check that the fix is what's live. (The smoke test checks the live site, so while a
   rollback is in place it is testing the rolled-back version, not your fix.)

**A direct push to `main`** (no pull request) opens a `direct-push` issue. {{GUARD_NOTE — for Vercel: "It is not deployed: Vercel shows that build as Canceled, and the next merged PR deploys it. To deploy it now in an emergency, add `SHIP_ALLOW_UNREVIEWED_DEPLOY=1` in Vercel → Settings → Environment Variables (Production), redeploy, then delete the variable."}}

{{DATA_ROLLBACK_NOTE — e.g. "Database migrations do **not** roll back with the app. If a release included one, ask Claude for a rollback script before undoing." Delete if none.}}

## Changing the rules

All in plain English, edit them like any doc:
- What the reviewer looks for: `.github/claude/review-guide.md`
- What may merge: `.github/claude/merge-policy.md`
- What `/ship` does: `.claude/commands/ship.md`
- Names and settings (check to wait for, enforce on/off, live address): `.github/ship-kit.yml`

Changes to the first, second and fourth take effect once they are merged to `main`.

## Moving parts

The workflow logic lives in the shared kit, [MeticMedia/ship-kit](https://github.com/MeticMedia/ship-kit).
The `ship-*.yml` files here are small stubs that call it. Don't edit the stubs: Claude
skips its review on any PR that changes them.

| Piece | File | Needs |
|---|---|---|
| Checks | `.github/workflows/checks.yml` (this project's own) | nothing |
| Claude review + approval verdict | `.github/workflows/ship-review.yml` | `CLAUDE_CODE_OAUTH_TOKEN` secret |
| @claude fixer | `.github/workflows/ship-fixer.yml` | same secret |
| Release record | `.github/workflows/ship-release.yml` | same secret (summary only) |
| Smoke tests | `.github/workflows/ship-smoke.yml` + `tests/smoke/` | `VERCEL_AUTOMATION_BYPASS_SECRET` secret |
| Direct-push alert | `.github/workflows/ship-push-alert.yml` | nothing |
| Production only from merged PRs (Vercel) | `vercel.json` `ignoreCommand` + `scripts/production-guard.sh` | nothing |
| Settings | `.github/ship-kit.yml` | nothing |
| No push to main | `.claude/settings.json` + `.claude/hooks/no-push-to-main.sh` | nothing |
| Merge asks first, no fake sign-off | `.claude/settings.json` + `.claude/hooks/no-merge.sh` | nothing |

The Claude token comes from `claude setup-token` and runs on your Claude plan. If reviews stop
appearing, the token has probably expired: make a new one and replace the secret (in every
repo that uses the kit).

{{PREVIEW_ACCESS_NOTE — for Vercel: "Previews sit behind Vercel's login. The smoke tests get past it with the bypass secret: Vercel → <project> → Settings → Deployment Protection → **Protection Bypass for Automation** → create one, then add it in GitHub as the `VERCEL_AUTOMATION_BYPASS_SECRET` repo secret. To add a page to the smoke tests, add its path to `tests/smoke/smoke.spec.ts`."}}
