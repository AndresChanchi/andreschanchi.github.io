# ADR 0003: Flexible escrow state machine with per-milestone terms

## Context
Freelance escrow requires secure payment release, refund on non-delivery,
and deterministic dispute resolution without a third-party arbitrator.
Negotiation between client and beneficiary happens off-chain (chat/email);
the contract commits the agreed terms on-chain and executes deterministically.

Each client and each agreement is unique (deadlines, prices, penalties). Terms
must not be hardcoded.

## Decision
### Per-milestone terms (negotiated off-chain, committed on-chain)

    struct MilestoneTerms {
        uint256 amount;                  // payment for this milestone
        uint256 deliveryDeadline;        // must deliver before (or in grace)
        uint256 gracePeriod;             // extra time with penalty (0 = none)
        uint256 latePenaltyBps;          // penalty if delivered in grace (0-10000)
        uint256 releaseWindow;           // client has this to release after delivery
        uint256 disputeWindow;           // after dispute, timeout before default split
        uint256 defaultClientShareBps;   // 0-10000, default split for timeout
    }

Defaults chosen by the client at creation. Beneficiary accepts implicitly
by delivering; if terms are unacceptable, they simply do not deliver and
client refunds after the deadline.

### Milestone state machine

    Pending ──markDelivered──▶ Delivered ──release──▶ Released
       │                         │  │
       │                         │  └──dispute──▶ Disputed
       │                         │                   │
       └──refundMilestone──▶ Refunded                ├─acceptSettlement──▶ Released (split)
                                                     └─finalizeDispute──▶ Released (default split)

### Terms behavior
- **Late delivery with penalty**: beneficiary delivers in `gracePeriod`
  after `deliveryDeadline`. `latePenaltyBps` is applied to `amount`. The
  penalty is refunded to the client immediately on release/claim/settlement.
  This models "interest" for missed deadlines.
- **Deadline amendment**: client can extend `deliveryDeadline` unilaterally
  for a Pending milestone (only forward, never shorten). Models "terms
  changed mid-flight" - the client is being generous with more time.
- **Auto-refund**: after `deliveryDeadline + gracePeriod`, anyone can call
  `refundMilestone` on a Pending milestone. Client receives full amount
  regardless of caller. This avoids stuck funds if client is unresponsive.

### Dispute resolution (no third party)
1. Client proposes `clientShareBps` (0-10000).
2. Beneficiary accepts -> funds split immediately.
3. No agreement within `disputeWindow` -> anyone can call `finalizeDispute`,
   which applies `defaultClientShareBps`.

### Refund
After `deliveryDeadline + gracePeriod`, `refundMilestone` is callable by
anyone. Refund always goes to the client.

## Consequences
- Each client/milestone can have unique terms; no hardcoded constants.
- Deterministic: same inputs produce same outcomes.
- `ReentrancyGuard` applied to all value-transfer functions.
- The `receive()` revert prevents accidental deposits.
- Fiat on/off ramp, pricing tiers, and credit model (client pays after
  delivery) are separate concerns; not part of this ADR.


## Addendum: Late release penalty

`lateReleasePenaltyBps` is applied when the beneficiary must call
`claimMilestone` (client did not release within `releaseWindow`). The
penalty is deducted from the beneficiary's payment and refunded to the
client. This models the "interest for late payment" without a third party.

## Addendum: Amount amendment

Client can propose a new amount (`proposeAmountAmendment`) for a Pending
milestone. Beneficiary must accept (`acceptAmountAmendment`) for the change
to take effect. If not accepted, the original amount stands. This allows
scope/price renegotiation without creating a new milestone.

## Addendum: Pricing bounded context

A separate `Pricing` contract calculates the final amount based on:
- Loyalty tiers (completed milestones): 2%, 5%, 10% discount.
- Payment method: crypto gets 5% discount, fiat gets 10% surcharge.

The frontend queries `Pricing.calculateAmount` before creating a milestone.
The escrow contract itself does not depend on Pricing (deterministic).
