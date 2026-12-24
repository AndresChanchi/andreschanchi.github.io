# ADR 0003: Escrow state machine and deterministic dispute resolution

## Context
Freelance escrow requires secure payment release, refund on non-delivery,
and dispute resolution without a third-party arbitrator. The contract must
be deterministic and auditable.

## Decision
Milestone state machine:

    Pending ──markDelivered──▶ Delivered ──release──▶ Released
       │                         │  │
       │                         │  └──dispute──▶ Disputed
       │                         │                   │
       └──refundMilestone──▶ Refunded                ├─acceptSettlement──▶ Released (split)
                                                     └─finalizeDispute (50/50 after 14d)──▶ Released

Timeouts:
- `deliveryDeadline`: beneficiary must mark delivered before this.
- `RELEASE_WINDOW` (7 days): client can release or dispute after delivery.
- `DISPUTE_WINDOW` (14 days): after this, anyone can finalize with 50/50 split.

Dispute resolution (no third party):
1. Client proposes `clientShareBps` (0-10000).
2. Beneficiary accepts -> funds split immediately.
3. If no agreement within 14 days, default 50/50 split.

Refund: client can refund any Pending milestone after `deliveryDeadline`.

## Consequences
- Deterministic: every milestone reaches exactly one terminal state
  (Released or Refunded), matching the timeout/refund two-branch pattern.
- No external arbitrator, no oracle, no admin keys beyond client/beneficiary.
- `ReentrancyGuard` applied to all value-transfer functions.
- Pricing tiers (loyalty discounts, crypto vs fiat) are a separate bounded
  context to be added in Phase 5.
