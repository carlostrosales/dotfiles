---
name: pipeline
description: Runs the gated 6-stage delivery pipeline (spec, plan, build, verify, review, ship). Use when the user invokes /pipeline, asks to start, resume, or continue a pipeline run, or asks for pipeline status.
---

# Pipeline Conductor

Drives a feature from idea to shipped through six gated stages. Each stage is its own skill, produces an artifact in `.pipeline/`, and cannot start until the previous stage's gate has passed. You are the conductor: determine the current stage from the artifacts on disk, run stages in order, and STOP at human gates.

## The Stages

| # | Stage | Skill | Artifact | Gate |
|---|-------|-------|----------|------|
| 1 | Spec | `pipeline-spec` | `.pipeline/spec.md` | Human approval |
| 2 | Plan | `pipeline-plan` | `.pipeline/plan.md` | Human approval |
| 3 | Build | `pipeline-build` | `.pipeline/build-log.md` | Mechanical: per-task tests + build green |
| 4 | Verify | `pipeline-verify` | `.pipeline/verify-report.md` | Mechanical: full suite, lint, types, build all green |
| 5 | Review | `pipeline-review` | `.pipeline/review.md` | Human approval (after Critical/Required findings fixed) |
| 6 | Ship | `pipeline-ship` | `.pipeline/ship-report.md` | Human approval BEFORE any push, merge, or deploy |

## The Artifact Contract

Every artifact starts with frontmatter:

```yaml
---
stage: spec | plan | build | verify | review | ship
status: in_progress | ready_for_review | approved | failed | complete
updated: YYYY-MM-DD
---
```

Status semantics:
- `in_progress` - stage is running, artifact is partial
- `ready_for_review` - stage output is done, waiting at a human gate
- `approved` - human passed the gate (they say "approved" in chat or edit the frontmatter)
- `complete` - mechanical gate passed (commands exited 0; never claimed from reading code)
- `failed` - mechanical gate failed; details in the artifact; loop back to the stage that owns the fix

## Conductor Procedure

1. **Determine state.** Read `.pipeline/*.md` frontmatter. The current stage is the first one whose artifact is missing or not yet `approved`/`complete`. If `.pipeline/` doesn't exist, the pipeline starts at spec.
2. **Report state.** One line: which stages are done, which gate you're at, what happens next.
3. **Run the current stage** by invoking its skill and following it exactly.
4. **At a human gate:** print a short summary of the artifact and STOP your turn. Do not advance, do not self-approve, do not interpret silence as approval. Resume only when the human approves, requests changes (loop the same stage), or aborts.
5. **At a mechanical gate:** run the gate commands. Exit 0 for all means mark `complete` and advance immediately. Any failure means mark `failed`, record the output in the artifact, and fix via the owning stage (build failures loop build; verify failures loop build with the report as input). Retry at most 3 times, then stop and escalate to the human with the failure output.
6. **Repeat** until ship is approved and executed, or the human stops the run.

## Rules

- Never skip a stage or reorder stages. If a stage is genuinely not applicable, write its artifact anyway stating why, and take it through its gate.
- Never edit an upstream artifact's status to unblock yourself. If the spec is wrong, loop back to `pipeline-spec` and take the revised spec through its gate again.
- If a downstream stage reveals an upstream mistake (plan reveals a spec gap, build reveals a plan gap), stop, update the upstream artifact, re-gate it, then continue. Cheaper now than after ship.
- `/pipeline status` means: report state (step 1-2) and stop.
- One pipeline run per branch. `.pipeline/` is committed with the code so state survives sessions and reviewers see the full trail.
