# {{PROJECT_NAME}} merge policy

Claude reads this file to decide whether a pull request is safe to merge into `main`.
It is the plain-English rulebook for the approval verdict at the end of the Claude review. Edit it freely; the review always uses the copy on `main`.

## Approve when ALL of these hold
- The "{{CHECK_NAME}}" check passed.
- No other check failed (one that has not run yet is fine).
- The Claude review has no unresolved 🔴 findings.
- The PR description says what changed and why.

## Block, and say why, when ANY of these hold
- Secrets, API keys, or `.env` values appear in the diff.
<!-- Installer: add this project's hard stops here, one per line. Examples:
- A database migration drops or renames a table or column.
- An API route reads or writes user data without checking who is signed in.
- Billing code changes and the PR description does not say how it was tested.
-->

## Needs {{OWNER_NAME}}'s explicit sign-off (block until {{OWNER_NAME}} comments "/signoff")
- Changes to the shipping system itself: anything under `.github/` or `.claude/`
  (workflows, the ship-kit config, this policy, the review guide, Claude's guardrails).
<!-- Installer: add the things only the owner should approve. Examples:
- Changes to sign-in, sign-up, or account deletion.
- Anything that sends email or notifications to customers.
- Changes to what the product tells or produces for customers.
-->

## Always fine
- Docs, marketing copy, styling, and tests, as long as the checks pass.
