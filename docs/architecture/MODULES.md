# Application Architecture

## Architecture
Modular Clean Architecture + MVVM + Repository Pattern.

## Feature Modules

identity
associations
membership
shares
cycles
draw
schedule
contributions
payments
payouts
settlements
fund
delays
reports
notifications
sync_qr
backup_restore
audit

## Shared Infrastructure
- Database
- Security
- Networking
- Design System
- Localization
- File Management
- Dependency Injection
- Error Handling
- Logging

## Rules
Each module owns its business logic and data access.
No circular dependencies are allowed.
