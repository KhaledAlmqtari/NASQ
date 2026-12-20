---
name: feature-module-development
description: Implements a complete application feature inside its own Modular Clean Architecture module with Presentation, Domain, Data, MVVM, repository contracts and tests.
---

# Feature Module Development Skill

Use when implementing or modifying any feature module.

## Procedure

1. Read the feature requirements.
2. Inspect the existing module.
3. Define entities and business invariants.
4. Define repository contracts in Domain.
5. Define use cases.
6. Implement Data models, mappers and data sources.
7. Implement repository adapters.
8. Implement ViewModels and presentation states.
9. Build screens and widgets.
10. Register dependencies.
11. Add unit and integration tests.
12. Update module documentation.

## Completion criteria

- No business rules in Widgets.
- No SQL in ViewModels.
- No Data implementation imported by Domain.
- No direct database access from Presentation.
- Loading, success, empty and error states are handled.
- All relevant tests pass.

Do not mark a module complete merely because its screen exists.
