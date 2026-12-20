---
name: code-review
description: Reviews Flutter and Dart changes for architectural violations, financial errors, security weaknesses, data loss, missing tests and maintainability issues.
---

# Code Review Skill

Use before merging or declaring a meaningful implementation complete.

## Review order

1. Business correctness.
2. Financial correctness.
3. Data integrity.
4. Security and authorization.
5. Architecture boundaries.
6. Error handling.
7. Test coverage.
8. Performance and maintainability.
9. UI and accessibility.

## Look for

- SQL in Presentation.
- Business rules inside widgets.
- Domain importing Data or Flutter UI.
- Circular feature dependencies.
- Floating-point money.
- Missing database transactions.
- Duplicate financial operations.
- Destructive data changes.
- Missing audit records.
- Unvalidated imported snapshots.
- Missing permission checks.
- Fake implementations presented as complete.
- Unhandled exceptions.
- Tests that do not cover failure cases.

## Report format

For each finding include:
- Severity.
- File and location.
- Explanation.
- Impact.
- Recommended correction.

Do not silently rewrite business requirements during review.
