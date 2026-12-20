# Development Workflow Rules

## Before coding

- Read relevant requirements.
- Inspect the existing implementation.
- Identify affected modules.
- Check module dependencies.
- Define acceptance criteria.
- Identify data migration impact.

## During coding

- Work in small, verifiable stages.
- Respect module boundaries.
- Keep business logic in Domain.
- Keep persistence logic in Data.
- Keep presentation logic in Presentation.
- Add tests with each meaningful feature.
- Update documentation.

## Before finishing

- Run relevant checks.
- Review changed files.
- Verify no unrelated files were modified.
- Verify no business requirement was omitted.
- Report remaining limitations.
- Report the next recommended task.

## Forbidden shortcuts

- No fake implementation presented as complete.
- No hardcoded production data.
- No silent removal of requirements.
- No ignored failing tests.
- No empty success handlers.
- No swallowed exceptions.
- No destructive database changes without migration.
