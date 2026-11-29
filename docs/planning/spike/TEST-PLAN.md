# Phase 0 spike: does Claude run inside a called workflow?

About an hour, most of it waiting for runs. Uses the cheapest model. Nothing here touches
a real project.

## The four questions

| # | Question | Why it matters |
|---|---|---|
| Q1 | Does the Claude action run at all when it sits inside a called (reusable) workflow? | If not, the whole "stub + kit" shape needs the fallback |
| Q2 | What does the "workflow must match the default branch" check compare: the project's stub, the kit's file, or both? | Decides whether kit updates can reach projects by moving a tag |
| Q3 | Do inline comments and the sticky comment still work? | They are the review |
| Q4 | Does a push made by the fixer start the checks and the review again? | Otherwise fixes go unreviewed |

## What's in this folder

```
kit/.github/workflows/spike-review.yml      -> into MeticMedia/ship-kit
kit/.github/workflows/spike-fixer.yml       -> into MeticMedia/ship-kit
sandbox/                                    -> the whole content of the sandbox repo
  .github/workflows/spike-review.yml           stub, calls the kit at @next
  .github/workflows/spike-fixer.yml            stub, calls the kit at @next
  .github/workflows/checks.yml                 a pretend "Type check and build"
  src/example.js, README.md
fallback/                                   -> only if Q1 or Q2 fails (see the end)
```

## Setup (once)

1. Create `MeticMedia/ship-kit` (public is recommended) and
   `MeticMedia/ship-kit-sandbox` (private, like the real projects).
2. Kit repo: put the two `kit/` workflow files on `main`. Create a tag called `next` on
   that commit and push it.
3. Sandbox repo: put everything under `sandbox/` on `main`.
4. Sandbox repo → Settings → Secrets and variables → Actions: add
   `CLAUDE_CODE_OAUTH_TOKEN`. Check the Claude GitHub app is installed on the sandbox.
5. Only if the kit repo is private: kit repo → Settings → Actions → General → Access →
   "Accessible from repositories owned by the user". (This is itself a test: see T6.)

In every run below, open the run in the sandbox's Actions tab, open the job, and expand
the **Probe** step. The lines starting with `PROBE` are the evidence. Copy them into the
results table at the bottom.

## T1. Does it run? (Q1, Q3)

1. In the sandbox, make a branch, change one line in `src/example.js`, open a PR.
2. Wait for the "Spike review" run (2 to 4 minutes).

Look for:
- The run exists and the job is not skipped. Its name in the PR's checks list (write
  down the exact text, expected something like `review / Spike review`).
- `PROBE event_name=pull_request` (if it says `workflow_call`, the kit's `if:` lines
  would never match: note it, this is fixable but must be known).
- `PROBE oidc.workflow_ref=` and `PROBE oidc.job_workflow_ref=`: write both down. The
  first should name the sandbox's stub, the second the kit's file `@refs/tags/next`.
- `PROBE yq=` shows a version (the real kit reads its settings file with it).
- `PROBE main README:` shows the first line of the sandbox's README.
- The Claude step is green, and the log shows it doing work (tool calls).
- On the PR: one inline comment "Spike: inline comment works." (**Q3**, from `claude[bot]`),
  one comment from `github-actions[bot]` saying "Claude ran inside a called workflow"
  (**Q1, Q3**), and a green "Spike approval" status.

If the Claude step fails, read its log for the reason. The refusal usually reads like
"workflow validation failed ... must have identical content to the version on the
repository's default branch". Then the sticky comment says "Claude did NOT produce a
report". Go to **If it fails**.

## T2. Comment-triggered run (Q1, Q3)

1. On the same PR, comment `/recheck`.

Look for: a new "Spike review" run; `PROBE event_name=issue_comment`; the **same** sticky
comment is updated (not a second one); a second inline comment appears (fine for the
spike).

## T3. What does "must match main" compare? (Q2)

Three small experiments. Each is one push.

**T3a. Change the stub in a PR.** New branch in the sandbox, add a comment line to
`.github/workflows/spike-review.yml`, open a PR.
- Expected: the Claude step refuses and the sticky says "did NOT produce a report".
  This confirms the check looks at the stub. Close the PR without merging.

**T3b. Update the kit, tag moved, kit `main` and `next` identical.** In the kit, change
`SPIKE VERSION: 1` to `2` in `spike-review.yml` on `main`, move the `next` tag to the new
commit, push it. Then push any small change to the open sandbox PR from T1.
- Expected: `SPIKE VERSION: 2` in the Probe step and Claude runs. This is "an update
  reached the project with no PR in the project".

**T3c. Kit tag differs from the kit's `main`.** In the kit, make a branch, change
`SPIKE VERSION` to `3` there only (do not merge), move `next` to that branch's commit,
push. Then push another small change to the sandbox PR.
- If Claude **runs** (and the log says version 3): the check ignores the kit's file.
  Best case. `v1` can sit behind `main`, and `next` can run ahead of it.
- If Claude **refuses**: the check compares the kit's file with the kit's own `main`.
  Then a tag can only ever point at exactly what is on the kit's `main`, the two-channel
  plan does not work as designed, and the fallback below is the better shape.
- Afterwards move `next` back to the kit's `main`.

## T4. Fixer push (Q4)

1. On the T1 PR, comment: `@claude add a one-line comment at the top of src/example.js`.
2. Wait for "Spike fixer" to finish and a new commit to appear on the PR.

Look for:
- The commit's author (expected `claude[bot]`).
- A new **Checks** run on that commit ("Type check and build").
- A new **Spike review** run on that commit, with the Claude step green (the review
  allows the `claude` bot), and the sticky comment's "Updated for commit" line showing
  the new commit.
- Whether GitHub held either run behind an "Approve and run" button. If so, note it.

If the fixer step itself refuses to run, that is Q1 again for comment events.

## T5. Two things at once (cheap extra)

Push twice to the PR within a few seconds. Expected: the first "Spike review" run is
cancelled, the second finishes, and the sticky comment is not overwritten by a
"did NOT produce a report" message from the cancelled run.

## T6. Private kit (only if you want the kit private)

With the kit private and the Access setting from Setup step 5, repeat T1. If the run
fails at the very start with "workflow was not found" or "not accessible", a private
kit does not work on the Free plan.

## Results to record

| Test | Result | Evidence (PROBE lines, links) |
|---|---|---|
| T1 Claude ran in a called workflow | | |
| T1 `event_name` seen inside the kit | | |
| T1 `oidc.workflow_ref` / `oidc.job_workflow_ref` | | |
| T1 exact check name shown on the PR | | |
| T1 inline comment + sticky comment | | |
| T2 comment-triggered run, sticky updated in place | | |
| T3a stub changed in PR → refused | | |
| T3b kit updated by moving tag → new version ran | | |
| T3c tag differs from kit `main` → ran / refused | | |
| T4 fixer push re-ran Checks and review | | |
| T5 cancelled run did not overwrite the comment | | |
| T6 private kit usable (if tried) | | |

**Pass, and go to phase 1:** T1, T2, T3b and T4 work, and T3c runs.

## If it fails

Work down this list and stop at the first that works.

1. **T1 passes but T3c refuses.** Called workflows work, but only when the kit's file is
   exactly what is on the kit's `main`. Tags that sit behind or ahead of `main` are out.
   Two ways to keep the shape:
   - **One channel:** stubs point at `@main`. Every merge into the kit is live in every
     project at once, with no sandbox stage. Simple, but risky.
   - **Two repos instead of two tags:** a second repo, `MeticMedia/ship-kit-next`, whose
     `main` the sandbox follows. A change is tried there, then the same change is merged
     into `MeticMedia/ship-kit`, whose `main` the real projects follow. Undo is a revert
     in the kit.
   If neither appeals, go to fallback 2.

2. **Composite action instead of a called workflow** (files in `fallback/`). The job
   (triggers, permissions, the `if:`) stays in each project's workflow file, and the kit
   supplies the *steps*. The "must match main" check then has only the project's own
   file to compare, which is the case GitHub and the Claude action already handle today.
   - Put `fallback/kit/actions/spike-review/action.yml` in the kit at that path, move
     `next`; put `fallback/sandbox/.github/workflows/spike-review-composite.yml` on the
     sandbox's `main`; open a PR and look for "Claude ran inside a composite action".
   - Then repeat T3b and T3c against it.
   - Cost: stubs grow from about 25 lines to about 45 (they hold the job settings), and
     any change to permissions or the trigger condition is a per-project PR again. The
     review logic, prompts and versions still live once, in the kit.

3. **Give the action GitHub's own token** (`github_token: ${{ github.token }}` on the
   Claude step) so it skips the sign-in step where the check happens. Unproven that this
   avoids the check. Costs if it does: inline comments come from `github-actions[bot]`
   instead of `claude[bot]`, and a fixer push made with that token does **not** start
   checks or reviews (GitHub's rule), so the fixer would need a personal access token.
   Acceptable for the review, poor for the fixer.

4. **Copied workflows plus a sync script** (option A in the brainstorm). The kit holds
   the full files; a script (or the installer) copies them into each project and opens a
   PR. Works for certain, but every kit update is an unreviewed PR in every project.

Whatever the outcome, write the results table into the kit's README before phase 1.
