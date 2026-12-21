---
description: Install or upgrade ship-kit (review, verdict, fixer, release, guardrails) in a project
argument-hint: "[path to the project, if it is not the current folder]"
---

Install ship-kit into a project. First draft: follow the steps in order, and stop and
ask whenever something does not match what a step expects.

You need two things on disk: the **kit** (this repository, with its `templates/` folder)
and the **project** (the repository being set up: $ARGUMENTS, or the current folder if
that is empty). If you can't find the kit's `templates/` folder, ask where the kit is
checked out, or fetch the files from `https://github.com/MeticMedia/ship-kit` on the `v1` branch.

Ground rules for this command:
- Work on a new branch in the project (for example `ship-kit-install`). Never push to
  the default branch, never merge, and never post the sign-off comment.
- Change nothing on GitHub or the deploy platform. Secrets and settings are the owner's
  job; you only print the checklist.
- Never put secrets, tokens or model identifiers in commit messages or the PR text.
- If any target file already exists, show the difference and ask before overwriting.

## 1. Read the project

Work out, and note what you could not work out:
- Default branch (`git symbolic-ref refs/remotes/origin/HEAD`), repo owner and name, and
  whether the repo is public or private (`gh api repos/<owner>/<repo>`), and which merge
  methods it allows (`allow_rebase_merge`: see the checklist).
- Stack and package manager (`package.json` and lockfile, `Package.swift`, an Xcode
  project, and so on), and the commands that type-check, build, lint and test it.
- Existing workflows in `.github/workflows/`: is there a checks workflow already, and
  what is the **job name** of the check a reviewer should wait for? Are there older
  copies of the ship loop (`claude-review.yml`, `claude-fixer.yml`, `release.yml`,
  `release-summary.yml`, `smoke.yml`)? If so this is a **migration**, not a fresh
  install: stop and follow the kit's migration notes with the owner instead.
- Deploy target: `vercel.json` or a `.vercel` folder, another platform, or none.
- Existing `.claude/settings.json`, hooks and commands (merge, never replace).
- Anything that hints at the project's real risks: database migrations, auth, payments,
  outgoing email, generated content customers rely on.

## 2. Ask the owner (one short batch of questions)

Offer your best guess for each; ask only what you could not work out.
1. Project name, and a one-line description for the reviewer.
2. The name to use in messages.
3. Who the release notes are for (for example "small-business owners").
4. Profile: `web-vercel`, or core only (review, fixer and guardrails with no deploy
   pieces). `ios` is planned and not available yet.
5. The check to wait for, and the commands `/ship` should run.
6. Can the fixer check its work on a Linux runner? If yes, with which commands?
7. For `web-vercel`: the live address customers use.
8. Enforce: should a BLOCK show as a red ✗ (recommended), or observe only to start?
9. The three or four things that must never merge without the owner's sign-off, and
   anything that should always block.
10. Optional pieces: does an outside form (for example "report a bug" on the website)
    open GitHub issues? If so, with which label (intake)? Do outside services call the
    site's webhooks (payments, shipping, e-signature)? If so, which addresses, for the
    daily scheduled check?

## 3. Write the files

Copy from the kit's `templates/` folder, then fill in. Leave the stubs exactly as they
are in the kit (do not reformat or re-comment them).

| From `templates/` | To, in the project | What to change |
|---|---|---|
| `workflows/ship-review.yml` | `.github/workflows/ship-review.yml` | nothing |
| `workflows/ship-fixer.yml` | `.github/workflows/ship-fixer.yml` | nothing |
| `workflows/ship-release.yml` | `.github/workflows/ship-release.yml` | nothing (web-vercel only) |
| `workflows/ship-smoke.yml` | `.github/workflows/ship-smoke.yml` | nothing (web-vercel only) |
| `workflows/checks.node-pnpm.yml` | `.github/workflows/checks.yml` | only if the project has no checks workflow and is Node + pnpm; adjust the steps |
| `workflows/ship-push-alert.yml` | `.github/workflows/ship-push-alert.yml` | nothing (assumes the default branch is `main`) |
| `workflows/ship-triage.yml` | `.github/workflows/ship-triage.yml` | nothing; only with intake (set `intake.label` in the config) |
| `workflows/ship-scheduled-smoke.yml` | `.github/workflows/ship-scheduled-smoke.yml` | nothing; web-vercel only, when there are `@scheduled` tests (webhooks.spec.ts) |
| `web-vercel/production-guard.sh` | `scripts/production-guard.sh` | web-vercel only; set `"ignoreCommand": "bash scripts/production-guard.sh"` in `vercel.json` (keep its other settings). If the Vercel project already has an Ignored Build Step in its settings, tell the owner: `vercel.json` overrides it |
| `ship-kit.yml` | `.github/ship-kit.yml` | every value, from the answers above |
| (none) | `package.json` | set `"engines": { "node": "<major>.x" }`: the project's one Node version, read by Vercel and every kit workflow. Match what production runs today (Vercel → Settings → Build and Deployment → Node.js Version). Remove `.nvmrc` and any `node-version:` numbers in the project's own workflows (use `node-version-file: package.json`) |
| `rules/review-guide.md` | `.github/claude/review-guide.md` | fill every `{{...}}`, write the project's real risk list, remove the installer notes |
| `rules/merge-policy.md` | `.github/claude/merge-policy.md` | same; keep the two baseline rules (secrets in the diff; changes under `.github/` or `.claude/` need sign-off) |
| `claude/hooks/*.sh` | `.claude/hooks/` | nothing (the owner's name comes from `owner.name` in the config); only if the default branch isn't `main`, set `PROTECTED_BRANCH` in `no-push-to-main.sh`; keep them executable |
| `claude/scripts/review-status.sh` | `.claude/scripts/review-status.sh` | nothing; keep it executable |
| `claude/settings.json` | `.claude/settings.json` | if one exists, merge the two `PreToolUse` entries into it |
| `claude/commands/ship.md`, `claude/commands/review-response.md` | `.claude/commands/` | nothing |
| `docs/shipping-runbook.md` | `docs/shipping-runbook.md` | fill every `{{...}}`, delete what doesn't apply |
| `web-vercel/playwright.config.ts`, `web-vercel/tests/smoke/*` | same paths at the project root | web-vercel only; fill in the page lists and the webhook list (delete `webhooks.spec.ts` if there are none); add `"smoke": "playwright test"` to `package.json` scripts and `@playwright/test` as a dev dependency; ignore `playwright-report/` and `test-results/` in `.gitignore` |

Checks before you go on:
- `checks.wait_for` in the config is exactly the job name in the checks workflow.
- Every `fixer.verify` command is plain: no quotes, commas, brackets, `$` or backticks.
- No `{{` is left anywhere in the files you wrote.
- Both hooks run: pipe a harmless sample through each, for example
  `echo '{"tool_input":{"command":"git push origin main"}}' | .claude/hooks/no-push-to-main.sh`
  must exit with code 2, and the same with `git status` must exit 0.
- Every YAML file you wrote parses.
- `bash <kit>/scripts/check-drift.sh <project>` reports no DIFFERS or MISSING lines.

## 4. Open the pull request

Commit on the branch, push, and open a PR titled "Install ship-kit". In the
description, say plainly:
- What was added, as a short list.
- That **Claude will not review this PR** and it will show "Claude didn't produce a
  report": the review only runs once the stub is on the default branch. The owner should
  read the diff, and merging it is their call.
- That the first full review will happen on the next PR after this one is merged.

## 5. Print the checklist for the owner

Print this, filled in, as the last thing you say:

**Before merging**
- [ ] In GitHub → the repo → Settings → Secrets and variables → Actions, add
      `CLAUDE_CODE_OAUTH_TOKEN` (from running `claude setup-token`; the same token as
      your other repos, but each repo needs its own copy).
- [ ] The Claude GitHub app is installed on this repo (https://github.com/apps/claude).
- [ ] web-vercel: add `VERCEL_AUTOMATION_BYPASS_SECRET` (Vercel → the project →
      Settings → Deployment Protection → Protection Bypass for Automation).
- [ ] If the kit repo is private: in the kit repo → Settings → Actions → General →
      Access, allow this repo to use its workflows.
- [ ] Settings → General → Pull Requests: turn **off** "Allow rebase merging" (keep merge
      and/or squash). The production guard can only recognise merge and squash commits
      as made by GitHub, so a rebase-merged PR would not deploy.
- [ ] Sessions that hold several repos, or start in a folder above your repos: install
      `templates/claude/cloud-session-guard.sh` as a user-level hook (kit README, "Sessions
      that hold several repos") with `TRUSTED_OWNERS` set to this repo's owner.
- [ ] Settings → Actions → General → Workflow permissions: nothing to change (the stubs
      ask for what they need), but "Allow GitHub Actions to create and approve pull
      requests" should stay off.

**After merging**
- [ ] Open a small test PR. Expect: checks, then one "Claude review" comment ending in
      APPROVE or BLOCK, and a "Claude approval" status in the merge box.
- [ ] Comment `/recheck` on it: the same comment should update within a few minutes.
- [ ] web-vercel: after the first production deploy, look for a new release on the
      Releases page and a green "Smoke test (production)".
- [ ] If the repo has branch protection (public repo, or a paid plan): consider making
      "Claude approval" a required status.

## Upgrading an existing install

When run in a project that already has `.github/ship-kit.yml`:
- Do not touch the stubs unless the kit's copy differs; if it does, say so clearly,
  because a PR that changes a stub gets no Claude review.
- Run `bash <kit>/scripts/check-drift.sh <project>` with the kit checked out at the
  channel the project follows, and offer to replace every file it lists as DIFFERS or
  MISSING with the kit's copy (kit-owned files hold no settings, so they are copied
  as they are). Move settings it flags as OLD (`node_version`) to `engines.node`.
- Add any new config fields with their default values, as comments.
- Never rewrite `review-guide.md`, `merge-policy.md` or the runbook; offer suggestions instead.
