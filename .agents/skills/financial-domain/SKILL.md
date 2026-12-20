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
