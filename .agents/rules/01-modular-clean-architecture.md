# Modular Clean Architecture Rules

## Architecture

Use:
- Modular Clean Architecture
- Feature-First structure
- MVVM
- Repository Pattern
- Dependency Injection

## Layers

Presentation:
- Pages
- Widgets
- ViewModels
- Providers
- UI states

Domain:
- Entities
- Value Objects
- Repository contracts
- Use Cases
- Domain services
- Business rules

Data:
- Models
- DTOs
- Mappers
- Repository implementations
- Local and remote data sources

## Dependency direction

- Presentation may depend on Domain.
- Data may depend on Domain.
- Domain must not depend on Presentation or Data.
- Domain must not import Flutter UI or database packages.
- Repository contracts belong to Domain.
- Repository implementations belong to Data.

## Module boundaries

- Every feature owns its business responsibility.
- No feature may directly access another feature's tables.
- Do not import another feature's internal Data implementation.
- Communicate through explicit public contracts.
- Avoid circular dependencies.
- Cross-feature workflows must have an explicit orchestrator.
- Shared code belongs in Core only when genuinely reusable.

## Avoid overengineering

- Do not create abstractions without a real use case.
- Do not create empty classes just to fill folders.
- Do not duplicate the same business rule in multiple modules.
- Keep modules independently testable.
