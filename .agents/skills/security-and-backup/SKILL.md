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
