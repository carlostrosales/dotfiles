---
name: pipeline-verify
description: Pipeline stage 4 of 6 - independently verifies the build against the spec's success criteria and quality gates. Use when the user invokes /pipeline-verify or the /pipeline conductor advances past build. Requires all plan.md tasks checked and build-log.md status complete.
---

# Pipeline Stage 4: Verify

Fresh-eyes verification that the built feature actually satisfies the spec. Build proved each task works in isolation; verify proves the whole thing works together and that every success criterion holds. Trust nothing from the build log - re-run everything. Output is `.pipeline/verify-report.md`. The stage gate is mechanical.

## Upstream Gate

Every task box in `.pipeline/plan.md` checked, and `.pipeline/build-log.md` has `status: complete`. If not, stop and report.

## Procedure

Run these in order and record exact commands and exit codes:

### 1. Mechanical checks (from the spec's Commands section)

- Full test suite
- Build
- Lint
- Type check

All must exit 0. Run them yourself in this session; do not reuse results claimed in the build log.

### 2. Success criteria, one by one

For each numbered criterion in `spec.md`, verify it and record evidence:

- Criteria checkable by command: run the command, record output.
- Criteria requiring runtime behavior: exercise the feature the way an end user would (run the app, hit the endpoint, drive the UI) and record what you observed. "The code looks like it does this" is not evidence.
- Criteria you cannot check in this environment: mark `UNVERIFIED` with the reason. Never mark a criterion PASS on inference.

### 3. Cross-cutting sweep

- Edge cases: null, empty, boundary values on new inputs
- Error paths: what happens when the new code's dependencies fail
- No debug statements, commented-out code, or stray TODOs introduced by the build
- No skipped or disabled tests; coverage did not decrease if tracked

## Report

Write `.pipeline/verify-report.md`:

```markdown
---
stage: verify
status: complete | failed
updated: YYYY-MM-DD
---

# Verify Report: [Feature Name]

## Mechanical Checks
| Check | Command | Exit | Result |
|-------|---------|------|--------|
| Tests | npm test | 0 | PASS |
| Build | npm run build | 0 | PASS |
| Lint  | npm run lint | 0 | PASS |
| Types | npx tsc --noEmit | 0 | PASS |

## Success Criteria
| # | Criterion | Result | Evidence |
|---|-----------|--------|----------|
| 1 | ... | PASS / FAIL / UNVERIFIED | [command output or observed behavior] |

## Failures
[For each FAIL: what was expected, what happened, suspected cause]
```

## Gate

Mechanical. `status: complete` only when every mechanical check exits 0 and every success criterion is PASS (or UNVERIFIED with a reason the human must see). Any FAIL means `status: failed`: the fix belongs to `pipeline-build` (add the failing case as a task, loop the build cycle), then re-run this stage in full. UNVERIFIED items don't block this gate but must be surfaced at the review and ship gates.

## Red Flags

- Reusing the build log's results instead of re-running commands
- Marking a criterion PASS because the code "clearly implements it"
- Fixing failures inline during verify instead of looping back through build
- A report with no evidence column filled in
