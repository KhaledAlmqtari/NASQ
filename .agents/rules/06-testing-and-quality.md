# Testing and Quality Rules

Every feature must have appropriate tests.

## Unit tests

- Domain entities.
- Value objects.
- Use cases.
- Business rules.
- Financial calculations.
- State transitions.

## Data tests

- Repository implementations.
- Data source behavior.
- Database constraints.
- Migration behavior.
- Mapping and serialization.

## Integration tests

- Cross-module workflows.
- Financial transactions.
- Backup and restore.
- Snapshot import.
- Permission enforcement.

## Acceptance tests

Test requirements from the approved requirements document.

## Quality gate

Before declaring a task complete:

1. Run formatter.
2. Run static analysis.
3. Run relevant unit tests.
4. Run relevant integration tests.
5. Verify database migrations.
6. Report all failures honestly.
7. Do not suppress warnings merely to obtain a clean result.
