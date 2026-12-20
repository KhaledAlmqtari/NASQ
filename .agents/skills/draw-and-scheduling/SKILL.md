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
