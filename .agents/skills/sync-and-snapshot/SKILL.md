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
