# Association Management App - Agent Instructions

You are working on a real financial association management
application, not a demo or disposable prototype.

## Mandatory architecture

- Modular Clean Architecture.
- Feature-First organization.
- MVVM for presentation.
- Repository Pattern for data access.
- Dependency Injection.
- SQLite local-first persistence.

## Mandatory behavior

1. Read the project documentation before implementation.
2. Respect all confirmed business requirements.
3. Never invent financial rules.
4. Never silently change an approved business rule.
5. Never remove an existing feature to simplify development.
6. Never replace real functionality with mock data.
7. Never leave buttons or actions non-functional.
8. Never claim a feature is complete without tests.
9. Preserve historical financial records.
10. Do not introduce circular module dependencies.

## Required first phase

Before implementing application features:

- Inspect the existing project.
- Read all available requirements.
- Identify ambiguities and contradictions.
- Produce a module dependency map.
- Produce a database ERD.
- Produce a data dictionary.
- Define database constraints and migrations.
- Define financial invariants.
- Define acceptance tests.
- Present unresolved business decisions for approval.

Do not start full feature implementation until this
analysis and design package is ready.

## Financial correctness

- Store money as integer minor units.
- Never use float or double for monetary values.
- Use atomic transactions for related financial changes.
- Preserve original transactions and record reversals.
- Distinguish obligations from actual cash movements.
- Every correction must have an audit trail.

## Local-first requirements

- Core application operations must work offline.
- SQLite is the local source of truth.
- Protect sensitive local data.
- Backups must be encrypted.
- Snapshot imports must be validated and atomic.
- Failed imports must not damage existing data.

## Communication

- Explain important architectural decisions.
- Report files created and changed.
- Report tests executed and their results.
- Identify incomplete work honestly.
- Ask before changing an unresolved business rule.
