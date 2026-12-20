---
name: pipeline-build
description: Pipeline stage 3 of 6 - implements the approved plan task by task, test-first, checking off tasks as their gates pass. Use when the user invokes /pipeline-build or the /pipeline conductor advances past the plan gate. Requires .pipeline/plan.md with status approved.
---

# Pipeline Stage 3: Build

Execute the plan one task at a time, test-first, in thin vertical slices. Each task passes its own mechanical gate (its Verify commands exit 0) before its box is checked and the next task starts. Output is `.pipeline/build-log.md` plus the checked-off boxes in `plan.md`. The stage gate is mechanical.

## Upstream Gate

`.pipeline/plan.md` must exist with `status: approved`. If not, stop and report. Read the spec's Commands and Boundaries sections and the plan's task list before starting.

## Per-Task Cycle

For each unchecked task, in plan order:

```
RED -> GREEN -> REFACTOR -> VERIFY -> CHECK OFF -> next task
```

1. **RED:** Write a failing test for the task's acceptance criteria first. It must fail; a test that passes immediately proves nothing. For bug-fix tasks, the failing test IS the bug reproduction - never fix before reproducing.
2. **GREEN:** Write the minimum code that makes it pass. Simplest thing that could work; naive and obviously correct beats clever.
3. **REFACTOR:** With tests green, improve names, remove duplication. Re-run tests after each refactor step.
4. **VERIFY (task gate):** Run the task's Verify commands plus the spec's Test and Build commands. All must exit 0. Never mark a task done from reading code.
5. **CHECK OFF:** Tick the task's `- [ ] Done` box in `plan.md`, append a build-log entry. If the spec's Boundaries permit committing, commit the task with a descriptive message; otherwise leave changes uncommitted and note that in the log.

At each plan **Checkpoint**, run the full suite and build before proceeding.

## Rules

- **Simplicity first.** No abstraction until the third use case demands it. Three similar lines beat a premature framework.
- **Scope discipline.** Touch only what the task requires. No drive-by cleanups, no features the spec doesn't ask for. Note out-of-scope observations in the build log instead of fixing them.
- **One task at a time.** Don't interleave tasks or batch several before verifying. More than ~100 lines written without running tests is a red flag.
- **Keep it compilable.** The project builds and existing tests pass after every task. Never leave the codebase broken between tasks.
- **Test behavior, not internals.** Assert on outcomes, not on which methods were called. Prefer real implementations over mocks; mock only slow or non-deterministic boundaries.
- **Blocked by the plan?** If a task can't be implemented as written (plan gap, spec gap), stop, record why in the build log, and loop back: upstream artifact gets revised and re-gated before you continue.

## Build Log

Maintain `.pipeline/build-log.md`:

```markdown
---
stage: build
status: in_progress | complete | failed
updated: YYYY-MM-DD
---

# Build Log: [Feature Name]

## Task 1: [title] - DONE
- Tests added: [files]
- Verify: `npm test -- --grep "..."` exit 0, `npm run build` exit 0
- Commit: [hash or "uncommitted per boundaries"]

## Noticed, not touched
- [Out-of-scope observation -> candidate future task]
```

## Gate

Mechanical. The stage is `complete` when every task box in `plan.md` is checked and the spec's Test and Build commands exit 0 on the final state. Record the final command outputs in the build log. On persistent failure (3 attempts on a task), set `status: failed` with the failing output and stop for the human.

## Red Flags

- Code written before its failing test
- A checked-off task whose Verify commands were never run
- Tests skipped or deleted to make the suite pass
- Scope creep: "while I'm here" changes outside the current task
