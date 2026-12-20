---
name: pipeline-spec
description: Pipeline stage 1 of 6 - writes the specification artifact. Use when the user invokes /pipeline-spec or the /pipeline conductor starts a new run. Requires no upstream artifact.
---

# Pipeline Stage 1: Spec

Write a structured specification before any code. The spec is the shared source of truth: what we're building, why, and how we'll know it's done. Output is `.pipeline/spec.md`, and this stage ends at a human gate.

## Upstream Gate

None. This stage starts the pipeline. If `.pipeline/spec.md` already exists, you are revising it: make the changes, reset `status: ready_for_review`, and re-gate.

## Procedure

### 1. Surface assumptions before writing anything

List what you're assuming and ask the human to correct you:

```
ASSUMPTIONS I'M MAKING:
1. This is a web app (not native mobile)
2. Auth is session-cookie based (not JWT)
3. Database is PostgreSQL (existing Prisma schema)
-> Correct me now or I'll proceed with these.
```

Don't silently fill in ambiguous requirements. Assumptions are the most dangerous form of misunderstanding, and surfacing them is the entire point of this stage. Ask clarifying questions until requirements are concrete enough to write testable success criteria.

### 2. Reframe vague requirements as success criteria

```
REQUIREMENT: "Make the dashboard faster"

REFRAMED:
- Dashboard LCP < 2.5s on 4G
- Initial data load < 500ms
- No layout shift during load (CLS < 0.1)
-> Are these the right targets?
```

Every requirement becomes a specific, checkable condition. `pipeline-verify` will check these one by one later, so write them as things a command or a manual check can confirm.

### 3. Write `.pipeline/spec.md`

```markdown
---
stage: spec
status: ready_for_review
updated: YYYY-MM-DD
---

# Spec: [Feature Name]

## Objective
[What we're building and why. Who the user is. User stories or acceptance criteria.]

## Tech Stack
[Framework, language, key dependencies with versions]

## Commands
[Full executable commands - these are the pipeline's mechanical gates]
Build: npm run build
Test: npm test
Lint: npm run lint
Types: npx tsc --noEmit
Dev: npm run dev

## Project Structure
[Where source, tests, and docs live for this feature]

## Code Style
[One real snippet showing conventions beats three paragraphs describing them]

## Testing Strategy
[Framework, where tests live, which test levels for which concerns]

## Boundaries
- Always: [run tests before commits, validate inputs, ...]
- Ask first: [schema changes, new dependencies, CI changes, commits/pushes, ...]
- Never: [commit secrets, edit vendor dirs, remove failing tests, ...]

## Success Criteria
[Numbered, specific, testable. pipeline-verify checks each one.]
1. ...
2. ...

## Open Questions
[Anything unresolved that needs human input]
```

The **Commands** section is load-bearing: `pipeline-build` and `pipeline-verify` run exactly these commands as their mechanical gates. Verify each command actually works before writing it into the spec.

## Gate

Human. Write the artifact with `status: ready_for_review`, print a summary (objective, success criteria, open questions), and STOP. Do not start planning. The human approves by saying "approved" or editing status to `approved`; if they request changes, revise and re-gate.

## Red Flags

- Writing code or a plan during this stage
- Success criteria that can't be checked by a command or a concrete manual step
- An empty Open Questions section on a feature with any ambiguity
- Skipping the assumptions list because "it's obvious what to build"
