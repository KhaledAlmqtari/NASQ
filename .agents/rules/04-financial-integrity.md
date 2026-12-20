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
