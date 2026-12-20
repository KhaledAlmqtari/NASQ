# Database and Storage Rules

## SQLite

- SQLite is the local persistent database.
- Use migrations for every schema change.
- Never modify a production schema without a migration.
- Define primary keys, foreign keys and unique constraints.
- Add indexes for frequently queried columns.
- Enable and verify foreign key enforcement.
- Use transactions for related writes.
- Keep database access inside Data sources.
- Do not expose database rows directly to Presentation.

## Data integrity

- Use stable identifiers.
- Preserve historical records.
- Avoid destructive migrations.
- Validate imported data before committing it.
- Use atomic replacement for official snapshots.
- Keep local-only preferences separate from official data.
- Maintain a clear ownership model for each table.

## Monetary data

- Store money as integer minor units.
- Never use floating-point values for money.
- Define currency precision explicitly.
- Validate arithmetic boundaries and overflow.

## Migrations

Every migration must include:
- Version number.
- Forward migration.
- Validation.
- Tests.
- Recovery considerations.
