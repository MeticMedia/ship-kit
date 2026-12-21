# ship-kit

One shared copy of the "ship loop", used by every project.

Status: `v1` is the stable channel, created 16 Dec 2026 after the kit ran in shadow mode
next to an existing review setup on a real web project (verdicts agreed on every push of
9 pull requests) and ran on its own on a second one (review, release and production smoke).
Branch `next` is the test channel.

- **Phase 0 spike (29 Nov 2026):** the kit runs as a called workflow; GitHub's
  "must match main" check looks only at the project's stub, so `next` can sit ahead of
  the kit's `main`; fixer pushes re-run checks and review. Channels are branches, not
  tags. Full table: `docs/planning/spike/RESULTS.md`.
- **Phase 1 drill (29 Nov 2026):** the full kit passed planted bug → BLOCK → `@claude`
  fix → APPROVE → `/recheck` → sign-off item BLOCK → `/signoff` APPROVE → new push BLOCK.
  Release and Vercel smoke were proven later on real projects.

## What it is

The loop that takes a change from Claude Code to production with a second pair of eyes:

| Step | What happens | Where the logic lives |
|---|---|---|
| `/ship` | Claude checks the work, self-reviews, opens a pull request | Copied into each project |
| Guardrails | Claude can't push to `main`, asks before merging, can't post your sign-off | Copied into each project |
| Claude review | One review per push, inline comments, one comment updated in place, ending in **APPROVE** or **BLOCK** and a "Claude approval" tick or cross | **This kit** |
| `/signoff`, `/recheck` | You clear sign-off items, or ask for a re-judge | **This kit** |
| `@claude` fixer | You ask on the PR, Claude pushes the fix | **This kit** |
| Release record | Each production deploy gets a tag, notes, and a plain-English summary | **This kit** |
| Smoke tests (Vercel) | A browser checks the preview and the live site after each deploy; a failing live site opens an issue | **This kit** |
| Direct-push alert | A push to `main` that didn't come from a merged PR opens an issue assigned to you | **This kit** |
| Production guard (Vercel) | Vercel skips production builds for commits that didn't come from a merged PR | Copied into each project |

Each project keeps only:

- **Four tiny workflow files** ("stubs", named `ship-*.yml`). They say when to run and
  pass the secrets, then hand over to this kit. They never need editing.
- **One settings file**, `.github/ship-kit.yml`: project name, your name, the check to
  wait for, the check commands, the live address, enforce on or off.
- **Two plain-English rule files**, `.github/claude/review-guide.md` (what to look for)
  and `.github/claude/merge-policy.md` (what may merge).
- **Its own checks workflow and smoke tests**, because those depend on the project.
- **The guardrail hooks, `/ship`, and the runbook**, copied from `templates/`.

The settings and the rules are always read from the project's `main` branch, so a pull
request cannot loosen the rules it is judged by.

## What's in this repo

```
.github/workflows/
  review.yml          the review + verdict
  fixer.yml           the @claude fixer
  release.yml         release tag + summary
  vercel-smoke.yml    smoke tests after a Vercel deploy, and the scheduled check (web-vercel)
  push-alert.yml      issue when something lands on main without a pull request
  triage.yml          optional: Claude triage of outside reports filed as issues
templates/
  workflows/          the stubs, and a starter checks workflow for Node + pnpm
  ship-kit.yml        starter settings file
  rules/              starter review guide and merge policy
  claude/             hooks, settings.json, /ship and /review-response, review-status.sh
  docs/               runbook template
  web-vercel/         starter Playwright config and smoke tests
.claude/commands/
  install-ship-kit.md the installer command
scripts/
  check-drift.sh      compares a project's kit-owned files with the templates
```

## How to install it into a repo

The quick way: open the project in Claude Code together with this kit and run
`/install-ship-kit`. (To have the command available in every project, copy
`.claude/commands/install-ship-kit.md` into `~/.claude/commands/` on your computer. In a
cloud session, ask Claude to "follow the install-ship-kit command from
MeticMedia/ship-kit".) Claude reads the project, asks you about nine questions, writes
the files on a branch, opens a PR, and prints a checklist.

What you do yourself, once per repo:

1. Add the `CLAUDE_CODE_OAUTH_TOKEN` secret (from `claude setup-token`). A personal
   GitHub account has no shared secrets, so every repo needs its own copy.
2. Make sure the Claude GitHub app is installed on the repo.
3. Vercel projects: add the `VERCEL_AUTOMATION_BYPASS_SECRET` secret.
4. Read and merge the install PR. **Claude will not review that PR**: the review only
   starts working once the stub is on `main`.
5. Open a small test PR and check you get a review, a verdict, and a "Claude approval"
   status.

By hand, it is the same thing: copy the files listed in the installer's table from
`templates/` and fill in every `{{...}}`.

## How updates flow

Projects don't copy the workflow logic; their stubs point at a **channel** in this repo.
Channels are branches (not tags), and both are moved by hand. Never create a tag with
the same name as a channel: `@v1` would then be ambiguous.

| Channel | Who follows it | What it is for |
|---|---|---|
| `next` | The sandbox repo, and any project trying a change early | Trying a change before anyone depends on it |
| `v1` | Every real project | The version in use |

A change goes: PR into this repo's `main` → move `next` to it → run the drill in the
sandbox (a planted bug gets a BLOCK; fix it; `/recheck`; `/signoff`; APPROVE; a new
push cancels the sign-off) → move `v1` to the same commit. From that moment every
project uses the new version, with no PR in any of them.

- **To undo an update**, move `v1` back to the previous commit. Keep a dated branch
  (for example `v1-2026-12-01`) each time you move it so there is something to go back to.
- **What is not updated this way:** the copied files (hooks, `/ship`, runbook, stubs).
  Re-run `/install-ship-kit` in a project to compare them with the kit and update them.
- **Stubs should almost never change.** When one must, that project's PR gets no Claude
  review, so read it yourself.
- **A change that would break old settings files** (renaming a setting, say) goes out as
  `v2`, and projects move to it one at a time.

Whoever can move `v1` controls the review in every project. Protect the `main`, `v1`
and `next` branches in this repo's settings (no force-push, no deletion) (free on a public repo), and treat a change here
as a sign-off item.

## Settings reference (`.github/ship-kit.yml`)

| Setting | What it does | Default if missing |
|---|---|---|
| `project.name` | Used in release notes | the repo's name |
| `project.description` | One line given to the reviewer | none |
| `owner.name` | Name used in messages | "the repo owner" |
| `checks.wait_for` | The check the review waits for (exact job name) | don't wait |
| `checks.notes` | Extra hint about other checks | none |
| `checks.commands` | What `/ship` runs | none |
| `review.enforce` | `true`: BLOCK is a red ✗. `false`: observe only | `true` |
| `fixer.setup` | `node-pnpm` or `none` | `none` |
| `fixer.verify` | The only commands the fixer may run before pushing | none |
| `release.audience` | Who the release summary is written for | none |
| `smoke.production_url` | The live address for production smoke tests | the deployment's own address |
| `smoke.command` | How smoke tests run after a deploy | `pnpm smoke` |
| `smoke.scheduled.grep`, `smoke.scheduled.browser` | Which tests the scheduled check runs, and whether it needs a browser | `@scheduled`, `false` |
| `intake.label`, `intake.daily_cap`, `intake.model` | Outside reports filed as issues with this label get triage, and the owner's `@claude` on them opens a fix PR. No label = off | off, 10, the kit's choice |
| `runbook` | Path of the runbook, named in the "production is failing" issue | `docs/shipping-runbook.md` |
| `review.model`, `fixer.model`, `release.model` | Override the Claude model for one job | the kit's choice |

**Node version:** not a setting here. Each project sets it once, as `"engines": { "node":
"24.x" }` in `package.json`; Vercel builds with it and every kit workflow reads it. The old
`fixer.node_version` and `smoke.node_version` settings still work, with a warning, when
`engines.node` is missing.

## Optional pieces

- **Intake (outside reports as issues).** A website form (or any other intake) opens a
  GitHub issue with the owner's token and the `intake.label` label, holding no personal
  details. The `ship-triage.yml` stub has Claude read the report and the code (read-only)
  and comment its findings; a real, fixable bug gets the `fixable` label and is assigned
  to the owner. Nothing is built from a stranger's report until the owner comments
  `@claude fix this` on the issue: the fixer then opens a fix PR (`Fixes #N`), which gets
  the normal review. Labels used: the intake label, `triaged`, `fixable`, `retriage` (add
  it to run triage again). At most `intake.daily_cap` triage runs a day.
- **Scheduled check (web-vercel).** The `ship-scheduled-smoke.yml` stub runs the smoke
  tests tagged `@scheduled` against the live site every day at 15:30 UTC, without the
  preview bypass secret, like an outsider. It catches what breaks without a deploy. The
  starter `tests/smoke/webhooks.spec.ts` checks that outside services can still reach the
  site's webhooks: hosting firewalls' bot protection can start challenging them after a
  settings change, and a blocked webhook fails silently. Failures of production smoke
  tests and of the scheduled check each keep one issue open (comments are added while it
  keeps failing) and close it when a run passes again. GitHub turns off scheduled
  workflows in public repos with no activity for 60 days.

## The working Claude session and the CI review

The review in CI is independent of the Claude session that wrote the code: it sees only
the code and the rules from `main`. The session sees the review's result like this:

- After opening a PR, `/ship` follows `/review-response`: it waits for the "Claude
  approval" verdict on its own commit (`.claude/scripts/review-status.sh`, REST only, so it
  works in cloud sessions), fixes 🔴 findings (at most two rounds), fixes small 🟡s, and
  ends with one report: the verdict, what it changed, and the one thing the owner has to
  do (sign off, merge, or decide). Run `/review-response` on its own for an existing PR.
- The verdict is read from a summary line the workflow writes into the review comment
  (`claude-review-meta`), never from Claude's prose, and only for the PR's current head
  commit and a status set after the session's last push. While a review runs, "Claude
  approval" is `pending`.
- The session can't talk its way to an approval: whether the owner signed off is decided
  by the workflow's code (an exact `/signoff` comment from the owner after the head commit
  arrived) and handed to the reviewer as a fact, and the reviewer is told that comments
  carry no authority. The hooks block a session from posting `@claude` (which would start
  the CI fixer on the same branch), setting commit statuses, or editing comments.
- The owner's `/signoff` becomes the last step on an already-clean PR. A push after it
  cancels it.

## Keeping `main` for merged pull requests (GitHub Free)

A private repo on GitHub Free can't refuse a direct push to `main`. Three pieces make
one harmless or at least loud. GitHub Pro's branch rules are the only real lock; these
stay useful alongside them.

- **Production guard (web-vercel).** `templates/web-vercel/production-guard.sh`, wired
  up as Vercel's Ignored Build Step (`"ignoreCommand": "bash scripts/production-guard.sh"`
  in `vercel.json`). A production build goes ahead only when GitHub made the commit,
  which is what a merged PR produces. A commit pushed straight to `main` shows as
  "Canceled" in Vercel and the live site doesn't change; the next merged PR deploys it.
  Previews, Instant Rollback and Promote are not affected. Turn off "Allow rebase merging"
  in the repo's settings: a rebase merge isn't recognised as a merged PR, so it wouldn't
  deploy. This is a guardrail against mistakes, not a lock: anyone can set a commit's
  committer address on their own computer. Emergency override: set
  `SHIP_ALLOW_UNREVIEWED_DEPLOY=1` in Vercel (Production), redeploy, remove it.
  Gap: a commit made in the github.com editor straight to `main` still deploys.
- **Direct-push alert.** The `ship-push-alert.yml` stub. Each push to the default branch
  whose newest commit isn't a merged PR opens an issue labelled `direct-push`, assigned
  to you, listing the commits. While it's open, more direct pushes are added as comments.
- **Sessions that hold several repos.** Claude Code only loads a repo's `.claude/` hooks
  when the session starts inside that repo. A cloud session holding several repos starts
  one folder up, and so does a local session started in a parent folder, so the
  guardrails are skipped. `templates/claude/cloud-session-guard.sh` is a user-level hook
  that runs each touched repo's own hooks. Set `TRUSTED_OWNERS` in it to your GitHub
  user or organization: only repos whose `origin` is under one of those owners get their
  hooks run, so a stranger's repo cloned into the session can't run code through it.
  Install it into `~/.claude/hooks/` (from the cloud environment's setup script, or by
  hand on your computer) and register it in `~/.claude/settings.json` as a `Bash`
  `PreToolUse` hook whose command is `bash ~/.claude/hooks/cloud-session-guard.sh`
  (calling it through `bash` keeps it working even if the file loses its first line).

## Known limits

Carried over unchanged from the original loop; the kit does not fix them.

- **On GitHub Free with a private repo, every gate is advisory.** A red ✗ cannot stop a
  merge. Read the verdict before you click merge.
- **A PR that changes a stub gets no Claude review** (GitHub only runs Claude when the
  workflow file matches `main`). The comment will say "Claude didn't produce a report".
- **The first PR in a new repo is unreviewed**, for the same reason.
- **`/signoff` is "a comment from the repo owner's account".** Claude Code sessions act as
  your account. The exact-match rule and the hook make a fake sign-off hard, not impossible.
- **The hooks are a seatbelt, not a lock.** They only exist in repos they were copied
  into, and only stop Claude Code, not a person or another tool.
- **One Claude token per repo.** When it expires, reviews stop silently in every repo
  until you replace each copy.
- **All repos share one Claude plan allowance and one pool of Actions minutes.** Each push
  to a PR is one review run; each `/signoff` or `/recheck` is another (a short one).
- **A bad kit release reaches every project at once.** That is what `next` and the
  sandbox drill are for.
- **Changes to settings and rules only count once merged to `main`.**
- **One app per repo.** No monorepo support.
- **Inline findings over REST.** Whether a review thread is "resolved" is only available
  through GitHub's GraphQL API, which cloud sessions can't use, so `review-status.sh`
  lists every inline finding on the head commit; the review comment says which still apply.
- **Adapters:** only `web-vercel` exists. The Vercel smoke tests assume Node, pnpm and
  Playwright. `ios` is planned.
- **`fixer.verify` commands must be plain** (no quotes, commas, brackets or `$`).
