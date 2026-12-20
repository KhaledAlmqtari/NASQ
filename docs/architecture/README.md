# Modular Clean Architecture

Architecture:
- Modular Clean Architecture
- Feature First
- MVVM
- Repository Pattern
- Dependency Injection

## Layers

### Presentation
Contains:
- Pages
- Widgets
- ViewModels
- Providers
- UI States

Presentation must not access the database directly.

### Domain
Contains:
- Entities
- Value Objects
- Repository Contracts
- Use Cases
- Business Rules
- Domain Services

Domain must not depend on Flutter UI, SQLite,
networking implementations, or external frameworks.

### Data
Contains:
- Data Models
- DTOs
- Mappers
- Repository Implementations
- Local Data Sources
- Remote Data Sources

Data implements the repository contracts defined
by the Domain layer.

## Dependency Rules

1. Presentation depends on Domain.
2. Data depends on Domain.
3. Domain does not depend on Presentation or Data.
4. Features must not access another feature's database tables directly.
5. Features communicate through explicit contracts.
6. Circular dependencies are forbidden.
7. Business rules must not be duplicated.
8. Financial operations must use atomic database transactions
   whenever multiple related records must be committed together.

## Feature Modules

Each feature owns its:
- Presentation
- Domain
- Data
- Unit tests
- Integration tests
- Documentation

Do not create unnecessary abstractions or empty
business classes merely to satisfy the folder structure.
