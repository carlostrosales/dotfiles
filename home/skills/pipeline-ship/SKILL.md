---
name: pipeline-ship
description: Pipeline stage 6 of 6 - final pre-ship checklist, rollback plan, and the human go/no-go before anything leaves the machine. Use when the user invokes /pipeline-ship or the /pipeline conductor advances past the review gate. Requires .pipeline/review.md with status approved.
---

# Pipeline Stage 6: Ship

The last gate before the change leaves this machine. Shipping means any outward action: push, merge, publish, deploy. The goal is a launch that is reversible, observable, and explicitly approved. Output is `.pipeline/ship-report.md`, and NOTHING is pushed, merged, or deployed until the human approves it.

## Upstream Gate

`.pipeline/review.md` with `status: approved`. If not, stop and report.

## Procedure

### 1. Pre-ship checklist

Work through each item; mark PASS, FAIL, or N/A (with one line of why for every N/A - skipping silently is not allowed):

**Code**
- [ ] Full suite, build, lint, types green on the final commit (re-run if anything changed since verify)
- [ ] No unresolved TODOs, debug statements, or commented-out code
- [ ] Working tree clean; every change committed with a descriptive message

**Security**
- [ ] No secrets in code, config, or history
- [ ] Dependency audit shows no critical/high vulnerabilities
- [ ] Input validation and auth checks confirmed on new endpoints

**Operations** (for deployable services; N/A for libraries and dotfiles)
- [ ] Env vars, migrations, and infra changes documented and ready
- [ ] Health check, error reporting, and logging in place for the new code
- [ ] New feature behind a flag if it warrants a kill switch

**Documentation**
- [ ] README / API docs / changelog updated where the change demands it
- [ ] ADR written if an architectural decision was made

### 2. Rollback plan

Every ship needs one before it happens:

```markdown
## Rollback
- Trigger conditions: [error rate, broken flow, user reports]
- Steps: [disable flag | git revert <hash> and push | redeploy previous]
- Data considerations: [migration rollback, data written by the feature]
- Time to roll back: [estimate]
```

### 3. Staged rollout (when applicable)

For user-facing services: deploy flag-off, enable for the team, then canary a small percentage before full rollout, watching error rate and latency at each step. For small projects, the equivalent is: merge, then exercise the critical flow once in the real environment before calling it done.

### 4. Write `.pipeline/ship-report.md`

```markdown
---
stage: ship
status: ready_for_review | approved | complete
updated: YYYY-MM-DD
---

# Ship Report: [Feature Name]

## Checklist
[table of items with PASS/FAIL/N/A + reasons]

## Rollback Plan
[as above]

## Proposed Ship Action
[Exactly what will be executed on approval: the branch, the target, the commands]

## Post-Ship Verification
[What will be checked immediately after: health endpoint, error dashboard, manual flow]
```

## Gate

Human, and it is the hardest gate in the pipeline. Set `status: ready_for_review`, print the checklist summary, the rollback plan, and the exact ship action, then STOP. Execute the ship action only after explicit approval, exactly as written. After shipping, run the post-ship verification, record results in the report, and set `status: complete`. If post-ship verification fails, execute the rollback plan and report.

## Red Flags

- Any push, merge, or deploy before the human approves
- A ship action that differs from what was approved
- FAIL items rationalized as "probably fine"
- No rollback plan, or one that has never been thought through
- Nobody watching after the ship: post-ship verification skipped
