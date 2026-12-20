---
name: pipeline-review
description: Pipeline stage 5 of 6 - reviews the full change across correctness, readability, architecture, security, and performance. Use when the user invokes /pipeline-review or the /pipeline conductor advances past verify. Requires .pipeline/verify-report.md with status complete.
---

# Pipeline Stage 5: Review

Multi-axis review of the complete diff before it can ship. Verify proved the feature works; review judges whether the code should enter the main branch. The approval standard: the change definitely improves overall code health, even if imperfect. Output is `.pipeline/review.md`, and this stage ends at a human gate.

## Upstream Gate

`.pipeline/verify-report.md` with `status: complete`. If not, stop and report. Read the spec, the plan, and the verify report (including any UNVERIFIED items) before reviewing.

## Procedure

### 1. Review the full diff, tests first

Diff the branch against its base (`git diff <base>...HEAD`). Start with the tests: do they test behavior rather than implementation, cover edge cases, and have names that read like a specification? Would they catch a regression?

### 2. Walk the five axes

For each changed file:

1. **Correctness** - matches spec and tasks; edge cases and error paths handled; no off-by-one, race, or state inconsistencies.
2. **Readability** - understandable without the author explaining it; no clever tricks; abstractions earn their complexity (no generalizing before the third use case); no dead code, debug leftovers, or conditionals bolted onto unrelated flows.
3. **Architecture** - follows existing patterns or justifies a new one; clean module boundaries; dependencies flow one direction; no feature logic leaking into shared modules; refactors reduce complexity rather than relocate it.
4. **Security** - input validated at boundaries; no secrets in code or logs; auth checks where needed; queries parameterized; external data treated as untrusted. (Deep dive: `security-and-hardening`.)
5. **Performance** - no N+1 patterns, unbounded loops, missing pagination, or heavy work in hot paths. (Deep dive: `performance-optimization`.)

### 3. Categorize every finding

| Prefix | Meaning | Action |
|--------|---------|--------|
| **Critical:** | Security hole, data loss, broken functionality | Blocks - must fix |
| *(none)* | Required change | Must fix before gate |
| **Consider:** | Worth doing, not required | Author's call |
| **Nit:** | Style preference | Optional |

Lead with what matters: order findings by leverage. One structural problem outranks ten nits; don't bury it. For every structural finding, propose the remedy, not just the problem.

### 4. Fix loop

Critical and Required findings go back through `pipeline-build` as tasks (with tests where applicable), then `pipeline-verify` re-runs, then re-review the changed areas. Repeat until no Critical/Required findings remain. Don't accept "I'll clean it up later."

## Report

Write `.pipeline/review.md`:

```markdown
---
stage: review
status: ready_for_review | approved
updated: YYYY-MM-DD
---

# Review: [Feature Name]

## Verdict
[Approve / fixes required - one paragraph]

## Findings
### Critical
### Required
### Consider / Nit
[Each: file:line, the issue, the proposed remedy, resolution status]

## Carried Forward
[UNVERIFIED items from verify-report; deferred Considers worth a future task]
```

## Gate

Human. When no Critical/Required findings remain open, set `status: ready_for_review`, print the verdict and remaining Consider/Nit items, and STOP. The human approves or requests changes. Be honest at this gate: don't rubber-stamp your own work, don't soften real issues, and quantify problems where possible.

## Red Flags

- Reviewing only whether tests pass (that was verify's job)
- Findings without severity labels or without proposed remedies
- Approving with an open Critical or Required finding
- A review of your own code that finds nothing at all
