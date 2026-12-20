---
name: testing-and-quality
description: Plans and executes unit, integration, acceptance, migration, security and regression tests for the modular Flutter financial application.
---

# Testing and Quality Skill

Use when creating tests, debugging defects or validating completion.

## Test pyramid

1. Domain unit tests.
2. Data and repository tests.
3. Presentation state tests.
4. Cross-module integration tests.
5. End-to-end acceptance tests.

## Required validation

- Run formatter.
- Run static analysis.
- Run relevant unit tests.
- Run integration tests.
- Verify database migrations.
- Verify financial invariants.
- Verify permission boundaries.
- Verify offline operation.
- Verify backup and restore.
- Verify snapshot import failure recovery.

## Test quality

- Test success and failure paths.
- Test boundary values.
- Test duplicate operations.
- Test interrupted operations.
- Use deterministic test data.
- Avoid tests that only verify implementation details.

Never report tests as passed unless they were actually run.
