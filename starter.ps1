
# ============================================================
# ASSOCIATION APP - PROJECT STARTER
# Modular Clean Architecture + MVVM + Repository Pattern
# Google Antigravity Rules & Agent Skills
# Flutter / Dart
# ============================================================

$ErrorActionPreference = "Stop"

$Root = $PSScriptRoot

# ------------------------------------------------------------
# 1. Helpers
# ------------------------------------------------------------

function New-ProjectDirectory {
    param([string]$Path)

    $FullPath = Join-Path $Root $Path

    if (-not (Test-Path $FullPath)) {
        New-Item -ItemType Directory -Path $FullPath -Force |
            Out-Null
    }

    $Keep = Join-Path $FullPath ".gitkeep"

    if (-not (Test-Path $Keep)) {
        New-Item -ItemType File -Path $Keep -Force |
            Out-Null
    }
}

function Write-ProjectFile {
    param(
        [string]$Path,
        [string]$Content
    )

    $FullPath = Join-Path $Root $Path
    $Parent = Split-Path $FullPath -Parent

    if (-not (Test-Path $Parent)) {
        New-Item -ItemType Directory -Path $Parent -Force |
            Out-Null
    }

    if (-not (Test-Path $FullPath)) {
        Set-Content -Path $FullPath -Value $Content -Encoding UTF8
        Write-Host "Created: $Path" -ForegroundColor Green
    }
    else {
        Write-Host "Preserved: $Path" -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Association App Project Generator" -ForegroundColor Cyan
Write-Host " Modular Clean Architecture + Antigravity" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ------------------------------------------------------------
# 2. Feature modules
# ------------------------------------------------------------

$Features = @(
    "identity",
    "associations",
    "membership",
    "shares",
    "cycles",
    "draw",
    "schedule",
    "contributions",
    "payments",
    "payouts",
    "settlements",
    "fund",
    "delays",
    "reports",
    "notifications",
    "sync_qr",
    "backup_restore",
    "audit"
)

# ------------------------------------------------------------
# 3. Main directories
# ------------------------------------------------------------

$Directories = @(
    "lib/app/bootstrap",
    "lib/app/config",
    "lib/app/router/routes",
    "lib/app/router/guards",
    "lib/app/lifecycle",
    "lib/app/workflows",

    "lib/core/constants",
    "lib/core/utils",
    "lib/core/extensions",
    "lib/core/errors",
    "lib/core/logging",
    "lib/core/permissions",
    "lib/core/platform",

    "lib/core/database/connection",
    "lib/core/database/migrations",
    "lib/core/database/tables",
    "lib/core/database/transactions",
    "lib/core/database/seeders",

    "lib/core/security/encryption",
    "lib/core/security/key_management",
    "lib/core/security/hashing",

    "lib/core/networking/clients",
    "lib/core/networking/interceptors",
    "lib/core/networking/connectivity",

    "lib/core/design_system/theme",
    "lib/core/design_system/colors",
    "lib/core/design_system/typography",
    "lib/core/design_system/components",
    "lib/core/design_system/animations",

    "lib/core/localization/translations",

    "lib/core/file_management/export",
    "lib/core/file_management/import",

    "lib/core/dependency_injection",

    "lib/shared/widgets",
    "lib/shared/dialogs",
    "lib/shared/formatters",
    "lib/shared/validators",
    "lib/shared/models",

    "assets/images",
    "assets/icons",
    "assets/fonts",
    "assets/translations",

    "test/helpers",
    "test/fixtures",
    "test/mocks",
    "test/unit",
    "test/integration",
    "integration_test",

    "docs/architecture",
    "docs/database",
    "docs/modules",
    "docs/testing",
    "docs/decisions",

    # Antigravity
    ".agents/rules",

    # Agent skills
    ".agents/skills"
)

# ------------------------------------------------------------
# 4. Feature architecture
# ------------------------------------------------------------

foreach ($Feature in $Features) {

    $Base = "lib/features/$Feature"

    $FeatureDirs = @(
        "$Base/presentation/pages",
        "$Base/presentation/widgets",
        "$Base/presentation/view_models",
        "$Base/presentation/providers",
        "$Base/presentation/states",

        "$Base/domain/entities",
        "$Base/domain/value_objects",
        "$Base/domain/repositories",
        "$Base/domain/use_cases",
        "$Base/domain/services",
        "$Base/domain/rules",

        "$Base/data/models",
        "$Base/data/mappers",
        "$Base/data/repositories",
        "$Base/data/datasources/local",
        "$Base/data/datasources/remote",
        "$Base/data/dtos",

        "test/unit/features/$Feature/presentation",
        "test/unit/features/$Feature/domain",
        "test/unit/features/$Feature/data",

        "test/integration/features/$Feature",

        "docs/modules/$Feature"
    )

    $Directories += $FeatureDirs
}

# ------------------------------------------------------------
# 5. Create directories
# ------------------------------------------------------------

foreach ($Directory in ($Directories | Select-Object -Unique)) {
    New-ProjectDirectory -Path $Directory
}

# ------------------------------------------------------------
# 6. Global project instructions
# ------------------------------------------------------------

$AgentInstructions = @'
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
'@

Write-ProjectFile "AGENTS.md" $AgentInstructions

# ------------------------------------------------------------
# 7. Permanent rules
# ------------------------------------------------------------

$Rules = @{}

$Rules["00-project-foundation.md"] = @'
# Project Foundation Rules

- This is a production-oriented financial application.
- Functional correctness is more important than speed of coding.
- Never build placeholder-only screens as completed features.
- Never use fake data in production flows.
- Never delete or rewrite existing user data without explicit
  migration and recovery planning.
- Follow the approved requirements document.
- Record important architectural decisions in docs/decisions.
- Keep documentation synchronized with implementation.
- Do not silently change business behavior.
- Report assumptions and unresolved questions.
- Do not mark work complete while critical tests fail.
'@

$Rules["01-modular-clean-architecture.md"] = @'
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
'@

$Rules["02-flutter-dart-standards.md"] = @'
# Flutter and Dart Standards

- Follow official Dart formatting conventions.
- Use sound null safety.
- Prefer immutable state and immutable domain entities.
- Use descriptive names.
- Avoid giant widgets and giant ViewModels.
- Extract reusable widgets when they have clear value.
- Keep UI rendering separate from business decisions.
- Never execute SQL inside Widgets or ViewModels.
- Use dependency injection instead of hidden global dependencies.
- Handle loading, success, empty and error states.
- Support Arabic RTL and English LTR.
- Use localization keys, not hardcoded UI text.
- Support light and dark themes.
- Make accessibility and responsive layouts part of implementation.
- Do not add dependencies without explaining their purpose.
- Check package compatibility before introducing packages.
'@

$Rules["03-database-and-storage.md"] = @'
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
'@

$Rules["04-financial-integrity.md"] = @'
# Financial Integrity Rules

This application handles real people's money.
Financial correctness is a critical invariant.

## Contribution calculations

- Share nominal value is informational only.
- Periodic contribution per share is agreed separately.
- Member contribution = active shares multiplied by
  periodic contribution per share.
- Each share represents one independent receiving turn.
- Number of turns equals active shares, not members.
- Receiving amount = total active shares multiplied by
  periodic contribution per share.

## Financial records

- A payment obligation is not a cash receipt.
- A payout entitlement is not proof of actual payment.
- A settlement obligation is not a completed settlement.
- Every actual cash movement must have a corresponding
  fund transaction.
- Never fabricate a cash movement to balance the fund.
- Distinguish cancellation of an erroneous entry from
  refunding money that was actually received.
- Preserve original financial transactions.
- Corrections and reversals must be separate audited records.

## Payment rules

- Partial payments are not accepted.
- Late payment must preserve the late history.
- Payment cancellation requires a reason.
- A payment must not be counted twice.
- A failed operation must not leave partial financial writes.

## Payout rules

- A payout is paid only after actual payment is confirmed.
- Insufficient cash must not be represented as paid.
- Reversals must preserve the original payout record.

## Settlement rules

- Preserve the member's actual payment history.
- Never erase past payouts.
- Calculate settlement from confirmed financial records.
- An unpaid settlement remains an outstanding obligation.

## Testing

Test:
- Zero values.
- Negative values.
- Large amounts.
- Multiple shares.
- Late contributions.
- Member exclusion.
- Member withdrawal.
- Insufficient fund balance.
- Duplicate payment attempts.
- Reversal and correction cases.
- Rounding and currency precision.
'@

$Rules["05-security-and-privacy.md"] = @'
# Security and Privacy Rules

- Never store passwords in plaintext.
- Use a suitable password hashing algorithm.
- Protect encryption keys using platform secure storage.
- Use authenticated encryption for sensitive backups.
- Never hardcode secrets or private keys.
- Never log passwords, keys, tokens or sensitive personal data.
- Apply role-based authorization in application use cases.
- Hiding a UI button is not authorization.
- Validate all imported files and external input.
- Verify signatures and integrity before snapshot import.
- Use short-lived, revocable update access tokens.
- Protect against replay and duplicate import operations.
- Keep audit records for privileged actions.
- Lock the application after the configured inactivity period.
- Treat biometric authentication as an optional local gate.
- Minimize personal information in notifications.
'@

$Rules["06-testing-and-quality.md"] = @'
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
'@

$Rules["07-workflow-and-delivery.md"] = @'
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
'@

foreach ($Name in $Rules.Keys) {
    Write-ProjectFile ".agents/rules/$Name" $Rules[$Name]
}

# ------------------------------------------------------------
# 8. Agent Skills
# ------------------------------------------------------------

$Skills = @{}

$Skills["architecture-design"] = @'
---
name: architecture-design
description: Designs and evaluates Modular Clean Architecture, feature boundaries, dependency direction, module contracts, MVVM and repository architecture for this Flutter financial application.
---

# Architecture Design Skill

Use this skill when planning architecture, creating modules,
reviewing dependencies or changing module boundaries.

## Procedure

1. Read AGENTS.md and architecture rules.
2. Inspect the existing folder structure.
3. Identify the business responsibility of each module.
4. Define public contracts and ownership boundaries.
5. Map allowed module dependencies.
6. Reject circular dependencies.
7. Keep Domain independent from Flutter and persistence.
8. Define cross-module workflows explicitly.
9. Document architectural decisions.
10. Add tests for critical architectural boundaries.

## Required output

- Module responsibility map.
- Dependency map.
- Layer structure.
- Public contracts.
- Data ownership.
- Risks and unresolved decisions.

Do not create unnecessary layers or abstractions.
'@

$Skills["feature-module-development"] = @'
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
'@

$Skills["database-engineering"] = @'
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
'@

$Skills["financial-domain"] = @'
---
name: financial-domain
description: Implements and verifies financial domain rules, contributions, payments, fund balance, payouts, settlements, reversals and integer money calculations.
---

# Financial Domain Skill

Use for any financial calculation or financial workflow.

## First principle

Financial accuracy is more important than implementation speed.

## Rules

- Use integer minor currency units.
- Never use float or double for monetary calculations.
- Keep calculations in Domain.
- Separate obligations from actual cash movements.
- Separate payment receipt from payment obligation.
- Separate payout entitlement from actual payout.
- Preserve all original financial records.
- Use explicit reversal and correction records.
- Require reasons for privileged financial corrections.
- Use atomic database transactions for related changes.

## Before implementation

Identify:
- Source of truth.
- Calculation formula.
- Preconditions.
- State transitions.
- Cash impact.
- Audit requirements.
- Failure scenarios.

## Mandatory test scenarios

- Multiple shares per member.
- Member joins after previous cycles.
- Late contributions.
- Member withdrawal.
- Member exclusion.
- Previously paid payouts.
- Unpaid settlement.
- Insufficient cash.
- Duplicate payment.
- Payment reversal.
- Payout reversal.
- Unexpected application interruption.

Never invent a financial rule when requirements are unclear.
Ask for clarification and document the unresolved rule.
'@

$Skills["draw-and-scheduling"] = @'
---
name: draw-and-scheduling
description: Implements share-based random draws, manual pre-approval ordering, draw approval, immutable history, receiving schedules, schedule changes and future turn recalculation.
---

# Draw and Scheduling Skill

Use for the draw, share ordering and receiving schedule modules.

## Draw rules

- Every active share has one independent receiving turn.
- The initial draw is fully randomized.
- The manager may manually edit the complete order before approval.
- Approval locks the draw against ordinary edits.
- Exceptional post-approval corrections require a reason.
- Record previous order, new order, actor and timestamp.
- Never rewrite completed receiving turns.
- Preserve the historical draw.

## Member additions

- Before first payout only, subject to approved rules.
- New shares are appended after existing turns.
- Do not rerun the original draw automatically.

## Share changes

- Before first payout, apply approved share change rules.
- Added shares go to the end of the order.
- Reduced shares are removed from the end of that member's turns.

## Exclusion and withdrawal

- Preserve completed turns.
- Preserve the required settlement appointment.
- Cancel future ordinary turns as specified.
- Recalculate future amounts using active shares.
- Preserve relative ordering unless an approved rule says otherwise.

## Required tests

- Random draw validity.
- No missing or duplicate shares.
- Manual order editing.
- Approval locking.
- Exceptional correction.
- New member insertion.
- Share increase and decrease.
- Exclusion after payout has started.
- Schedule recalculation.
'@

$Skills["security-and-backup"] = @'
---
name: security-and-backup
description: Implements local security, password protection, key management, encrypted SQLite storage, application locking, backup, restore and recovery workflows.
---

# Security and Backup Skill

Use for security, encryption, local authentication,
backup and restore tasks.

## Security

- Never store plaintext passwords.
- Use secure password hashing.
- Store cryptographic keys in platform secure storage.
- Use authenticated encryption.
- Never commit secrets.
- Avoid sensitive logs.
- Enforce authorization in Domain or application use cases.
- Lock the application after configured inactivity.

## Backup

- Encrypt backup data using a user-protected key or password.
- Use a modern password-based key derivation function.
- Use authenticated encryption.
- Include backup format version and integrity metadata.
- Verify backup integrity before restoration.
- Do not overwrite current data before successful validation.
- Use a safe temporary restore process.
- Report wrong passwords and corrupted files clearly.

## Recovery

- Never claim a forgotten backup password can be recovered
  without a valid recovery key.
- Preserve the previous database if restore fails.
- Test backup and restore across app versions.
'@

$Skills["sync-and-snapshot"] = @'
---
name: sync-and-snapshot
description: Implements QR-based official association snapshots, temporary encrypted transfer, validation, digital signatures, expiry, revocation and atomic offline imports.
---

# Sync and Snapshot Skill

Use for QR update codes, snapshot export, download and import.

## Direction

Official association data flows from manager to members.
Member-local changes must not silently modify the manager's
official association data.

## Snapshot requirements

Include:
- Association ID.
- Cycle ID.
- Snapshot ID.
- Monotonic version.
- Creation timestamp.
- Expiration timestamp.
- Integrity hash.
- Digital signature.
- Strong access token.
- Encrypted payload.

## Import procedure

1. Scan QR.
2. Validate QR structure.
3. Validate access expiry and revocation.
4. Download the snapshot securely.
5. Verify signature.
6. Verify integrity.
7. Decrypt.
8. Validate schema and business invariants.
9. Detect duplicate or outdated versions.
10. Prepare the import in an isolated transaction.
11. Commit atomically.
12. Preserve device-local preferences.
13. Report the result.

## Failure behavior

- Failed download must not damage local data.
- Failed validation must not replace local data.
- Repeated import must not duplicate payments or shares.
- Never trust an unsigned or invalid snapshot.
- Do not assume temporary cloud deletion removes every
  provider backup instantly.

Document provider retention and expiration behavior.
'@

$Skills["testing-and-quality"] = @'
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
'@

$Skills["code-review"] = @'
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
'@

foreach ($SkillName in $Skills.Keys) {

    $SkillDirectory = ".agents/skills/$SkillName"

    New-ProjectDirectory -Path $SkillDirectory

    Write-ProjectFile `
        "$SkillDirectory/SKILL.md" `
        $Skills[$SkillName]

    New-ProjectDirectory "$SkillDirectory/references"
    New-ProjectDirectory "$SkillDirectory/examples"
}

# ------------------------------------------------------------
# 9. Architecture documentation
# ------------------------------------------------------------

$ArchitectureDoc = @'
# Modular Clean Architecture

## Application architecture

Modular Clean Architecture
Feature-First
MVVM
Repository Pattern
Dependency Injection

## Feature layers

### Presentation
Pages, Widgets, ViewModels, Providers, States.

### Domain
Entities, Value Objects, Repository Contracts,
Use Cases, Domain Services, Business Rules.

### Data
Models, DTOs, Mappers, Repository Implementations,
Local and Remote Data Sources.

## Dependency direction

Presentation -> Domain
Data -> Domain

Domain has no dependency on Presentation or Data.

## Core infrastructure

- Database
- Security
- Networking
- Design System
- Localization
- File Management
- Dependency Injection
- Error Handling
- Logging

## Feature modules

1. identity
2. associations
3. membership
4. shares
5. cycles
6. draw
7. schedule
8. contributions
9. payments
10. payouts
11. settlements
12. fund
13. delays
14. reports
15. notifications
16. sync_qr
17. backup_restore
18. audit

## Rules

Each module owns its domain logic and repository contracts.
No circular dependencies.
No direct cross-module table access.
Use explicit contracts for module communication.
'@

Write-ProjectFile `
    "docs/architecture/README.md" `
    $ArchitectureDoc

# ------------------------------------------------------------
# 10. Module documentation
# ------------------------------------------------------------

foreach ($Feature in $Features) {

    $ModuleDoc = @"
# $Feature Module

## Responsibility
Describe the exact business responsibility of this module.

## Presentation
Pages, Widgets, ViewModels, Providers and States.

## Domain
Entities, Value Objects, Repository Contracts,
Use Cases, Services and Business Rules.

## Data
Models, DTOs, Mappers, Repository Implementations,
Local Data Sources and Remote Data Sources.

## Dependencies
Document allowed module dependencies and public contracts.

## Data ownership
List tables and records owned by this module.

## Business invariants
Document rules that must never be violated.

## Testing
Unit tests, integration tests and acceptance criteria.

## Open decisions
Document unresolved requirements.
"@

    Write-ProjectFile `
        "docs/modules/$Feature/README.md" `
        $ModuleDoc
}

# ------------------------------------------------------------
# 11. Module index
# ------------------------------------------------------------

$ModuleIndex = "# Feature Modules`n`n"

foreach ($Feature in $Features) {
    $ModuleIndex += "- $Feature`n"
}

Write-ProjectFile `
    "docs/architecture/MODULES.md" `
    $ModuleIndex

# ------------------------------------------------------------
# 12. Database documentation templates
# ------------------------------------------------------------

Write-ProjectFile "docs/database/ERD.md" @'
# Database ERD

To be completed during architecture analysis.

Document:
- Entities.
- Relationships.
- Cardinality.
- Primary keys.
- Foreign keys.
- Unique constraints.
- Indexes.
- Ownership by module.
- Historical data retention.
'@

Write-ProjectFile "docs/database/DATA_DICTIONARY.md" @'
# Data Dictionary

For every table and column document:
- Table name.
- Column name.
- Data type.
- Nullability.
- Default value.
- Primary/foreign key.
- Validation rules.
- Owning module.
- Business meaning.
'@

Write-ProjectFile "docs/decisions/ADR_TEMPLATE.md" @'
# Architecture Decision Record

## Title

## Status
Proposed / Accepted / Rejected / Superseded

## Context

## Decision

## Alternatives

## Consequences

## Related modules

## Date
'@

# ------------------------------------------------------------
# 13. Verify basic project structure
# ------------------------------------------------------------

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host " PROJECT FOUNDATION CREATED" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green

Write-Host "Feature modules : $($Features.Count)" -ForegroundColor Cyan
Write-Host "Agent skills    : $($Skills.Count)" -ForegroundColor Cyan
Write-Host "Agent rules     : $($Rules.Count)" -ForegroundColor Cyan

Write-Host ""
Write-Host "Important locations:" -ForegroundColor Yellow
Write-Host "  AGENTS.md"
Write-Host "  .agents/rules/"
Write-Host "  .agents/skills/"
Write-Host "  lib/features/"
Write-Host "  docs/architecture/"
Write-Host "  docs/database/"

Write-Host ""
Write-Host "Existing files were preserved." -ForegroundColor Green
Write-Host "Review AGENTS.md and docs before implementation."
Write-Host ""
