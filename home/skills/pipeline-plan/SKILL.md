---
name: pipeline-plan
description: Pipeline stage 2 of 6 - breaks the approved spec into ordered, verifiable tasks. Use when the user invokes /pipeline-plan or the /pipeline conductor advances past the spec gate. Requires .pipeline/spec.md with status approved.
---

# Pipeline Stage 2: Plan

Decompose the approved spec into small, verifiable tasks with explicit acceptance criteria. Every task must be implementable, testable, and verifiable in one focused session. Output is `.pipeline/plan.md`, and this stage ends at a human gate.

## Upstream Gate

`.pipeline/spec.md` must exist with `status: approved`. If it doesn't, stop and report which gate is unmet. Read the full spec before planning.

## Procedure

### 1. Read before planning

Operate read-only: read the spec and the relevant codebase sections, identify existing patterns and conventions, map dependencies between components, note risks. Write no code during this stage.

### 2. Map the dependency graph

Determine what must be built before what (schema before API models, models before endpoints, endpoints before UI). Implementation order follows the graph bottom-up.

### 3. Slice vertically

Build one complete feature path at a time, not one layer at a time:

```
Bad (horizontal):  Task 1: all schemas. Task 2: all endpoints. Task 3: all UI.
Good (vertical):   Task 1: user can register (schema + API + UI).
                   Task 2: user can log in (auth + API + UI).
```

Each slice leaves working, testable functionality. Put the riskiest slice early so failure is cheap.

### 4. Size tasks

| Size | Files | Example |
|------|-------|---------|
| S | 1-2 | One endpoint, one component |
| M | 3-5 | One feature slice |
| L+ | 5+ | Too large - break it down |

Break a task down further if acceptance criteria need more than 3 bullets, it touches two independent subsystems, or the title contains "and".

### 5. Write `.pipeline/plan.md`

```markdown
---
stage: plan
status: ready_for_review
updated: YYYY-MM-DD
---

# Plan: [Feature Name]

## Overview
[One paragraph]

## Architecture Decisions
- [Decision and rationale]

## Tasks

### Task 1: [Short title]
- [ ] Done
**Description:** [One paragraph]
**Acceptance:**
- [Specific, testable condition]
**Verify:** [Exact commands, e.g. `npm test -- --grep "registration"` plus build]
**Dependencies:** [Task numbers or "None"]
**Files:** [Likely touched]
**Size:** [S | M]

### Checkpoint: after Tasks 1-N
- [ ] Full suite passes, build clean, core flow works end to end

[...more tasks and checkpoints...]

## Risks
| Risk | Impact | Mitigation |
|------|--------|------------|

## Open Questions
[Anything needing human input]
```

The `- [ ] Done` boxes are the pipeline's build-progress state: `pipeline-build` checks them off one at a time, and `pipeline-verify` refuses to run until all are checked. Insert a checkpoint after every 2-3 tasks.

## Gate

Human. Write the artifact with `status: ready_for_review`, print a summary (task list with sizes, risks, open questions), and STOP. Do not start building. If the plan revealed a spec gap, say so: the spec must be revised and re-approved first.

## Red Flags

- A task that says "implement the feature" with no acceptance criteria
- Tasks with no Verify commands
- All tasks L-sized, or no checkpoints between phases
- Planning work the spec doesn't ask for
