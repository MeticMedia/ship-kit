---
description: Check, review, and open a pull request for the current work
---

Ship the current work as a pull request. Stop and tell me if any step fails.

1. **Branch.** If I'm on the default branch (`main`), create a short descriptive
   branch for this work first. Never push to the default branch directly.
2. **Check.** Read `.github/ship-kit.yml` and run every command listed under
   `checks.commands`, in order. Fix anything that fails. If the list is empty,
   say so and carry on.
3. **Self-review.** Review the full diff against the default branch using the rules
   in `.github/claude/review-guide.md`. Fix any 🔴 findings, and list the 🟡 ones for me.
4. **Commit and push** with a clear message.
5. **Open the PR** with `gh pr create` (or `gh api repos/<owner>/<repo>/pulls` where
   `gh pr` isn't available, as in cloud sessions): a plain-English title, and a description
   that says what changed, why, and how it was tested (the merge policy in
   `.github/claude/merge-policy.md` requires this).
6. **Note the time** (UTC) you pushed.
7. **Respond to the CI review.** Follow `.claude/commands/review-response.md`, using
   `--after` with the time from step 6: wait for the review of your commit, fix what it
   finds (at most two rounds), and end with its report: the verdict, what you changed,
   and the one thing I need to do (sign off, merge, or decide something). Never sign
   off or merge yourself.
