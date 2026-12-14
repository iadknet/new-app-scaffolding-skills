---
name: prd-review
description: Review a PRD or its implementation, rank findings by severity, and run up to three automated readiness reviews per cycle.
license: MIT
---

# Review a PRD or Its Implementation

Review independently. The master's `Review Count` starts at 0 and tracks
automated PRD readiness attempts, up to 3 per cycle. `Review Status` starts at
`DRAFT` and becomes `APPROVED` when the PRD is ready.

## Review criteria

Inspect repository evidence, not only the prose. Check consistency, dependency
order, component boundaries, abstraction levels, separation of concerns,
testability, existing-code impact, technical debt, security implications, and
accidental complexity. Confirm each stage identifies affected durable
documentation or gives evidence that none needs to change.

Classify findings:

- `P1`: unsafe or fundamentally incorrect; blocks the gate.
- `P2`: material gap, inconsistency, boundary failure, or missing verification;
  blocks the gate.
- `P3`: useful improvement that does not block the stated outcome.

## PRD readiness workflow

1. Require `Review Status: DRAFT` before an automated attempt. If the count is
   already 3, skip to the human review in step 4.
2. Increment `Review Count` for the attempt. Review the current PRD and report
   findings by severity directly to the user.
3. If P1/P2 findings remain and the count is below 3, make or request authorized
   revisions within scope, then review again. If there are no P1/P2 findings,
   proceed to approval in step 5.
4. If P1/P2 findings remain after attempt 3, keep `Review Status: DRAFT` and
   hand off to a human reviewer. If they request material revisions and
   authorize another automated cycle, apply the revisions and reset the count
   to 0 before reviewing. If they explicitly approve, proceed to step 5.
5. On approval, set `Review Status: APPROVED` and set the master and stages to
   `Ready`. Update the index and run `prd-check`.
6. A later material revision resets the lifecycle to `Draft`, the review status
   to `DRAFT`, and the count to 0.

Do not create separate review-record files.

## Final-code workflow

1. Inspect the implementation diff, confirm the documentation matches the
   behavior, and rerun the checks listed in affected stages.
2. P1/P2 findings block completion. Make or request authorized fixes and review
   again; P3 findings do not block the stated outcome.
3. On a pass, mark documentation synchronization and final-code review checkboxes
   complete and set the master `Complete` only when every stage and checkbox is
   complete. Update the index, run `prd-check`, and leave `Review Status`
   and `Review Count` unchanged.

Never increment a count, reduce severity, or mark a checkbox complete merely to
pass validation.
