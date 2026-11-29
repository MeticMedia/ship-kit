# ship-kit

A reusable review, approval and release loop for Claude Code projects. Work in progress: this branch holds only the phase 0 spike workflows. The first full draft of the kit is on the `draft/v1` branch.

## Phase 0 spike results (29 Nov 2026, sandbox PR MeticMedia/ship-kit-sandbox#1)

| Test | Result |
|---|---|
| T1 Claude runs inside a called workflow | ✅ Inline comment, sticky comment and "Spike approval" status all posted |
| T1 `event_name` inside the kit | `pull_request` (the caller's event, so the kit's `if:` lines work) |
| T1 OIDC refs | `workflow_ref` = the project's stub; `job_workflow_ref` = `MeticMedia/ship-kit/.github/workflows/spike-review.yml@refs/heads/next` |
| T1 check name on the PR | `review / Spike review` |
| T1 `yq` on the runner | v4.54.3 |
| T2 comment-triggered run | ✅ `event_name=issue_comment`, sticky updated in place |
| T3a stub edited in a PR | Claude refuses ("must have identical content to the version on the repository's default branch"), as expected |
| T3b kit updated, `next` moved | ✅ New version ran with no PR in the project |
| T3c `next` ahead of the kit's `main` | ✅ Ran (version 3). The check compares only the project's stub, so channels can sit ahead of or behind `main` |
| T4 fixer push | ✅ Re-ran Checks and the review; no "Approve and run" hold |
| T5 two quick pushes | ✅ First run cancelled, no stub posted over the report |

Not tested: a private kit (T6); the kit is public.

**Conclusion:** the stub + called-workflow shape works, and the two-channel plan (`next` for the sandbox, `v1` for real projects) works. Channels are branches, not tags: this setup's git proxy can't push tags, and GitHub resolves `@next` / `@v1` the same way for branches.
