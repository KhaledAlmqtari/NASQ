---
name: database-engineering
description: Designs SQLite schemas, migrations, indexes, constraints, transactions, repository data sources and local persistence for the offline-first financial application.
---

# Database Engineering Skill

Use when creating or changing database tables, migrations,
queries, repositories or persistence behavior.

## Procedure

1. Inspect the current schema and migrations.
2. Identify table ownership by module.
3. Define entities, relations and cardinality.
4. Define primary and foreign keys.
5. Define unique constraints and indexes.
6. Define nullability and deletion behavior.
7. Design a forward migration.
8. Implement local data sources.
9. Implement repository adapters.
10. Test migration from previous versions.
11. Test rollback or recovery strategy where applicable.

## Critical rules

- Never make unversioned schema changes.
- Preserve historical financial records.
- Use atomic transactions.
- Prevent duplicate financial entries.
- Validate imported data before writes.
- Do not let features query another module's tables directly
  outside approved data contracts.

## Required documentation

- ERD.
- Data dictionary.
- Migration notes.
- Constraints.
- Index rationale.
- Data retention policy.
