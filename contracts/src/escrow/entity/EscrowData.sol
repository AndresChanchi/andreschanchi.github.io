// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

error NotClient();
error NotBeneficiary();
error MilestoneAlreadyReleased();
error MilestoneAlreadyRefunded();
error MilestoneNotDelivered();
error MilestoneNotPending();
error MilestoneOutOfBounds();
error DeliveryDeadlinePassed();
error GracePeriodNotConfigured();
error ReleaseWindowClosed();
error DisputeWindowClosed();
error NoDispute();
error InvalidShare();
error InvalidDeadline();
error InvalidAmendment();
error AmendmentNotPending();
error InvalidGracePeriod();
error InsufficientDeposit();
error TransferFailed();
error Reentrancy();

enum MilestoneState {
    Pending,
    Delivered,
    Released,
    Disputed,
    Refunded
}

/// @notice Per-milestone terms, negotiated off-chain and committed on-chain.
/// @dev Fields are not packed to keep ABI and validation simple.
struct MilestoneTerms {
    uint256 amount;
    uint256 deliveryDeadline;
    uint256 gracePeriod;
    uint256 latePenaltyBps;
    uint256 releaseWindow;
    uint256 disputeWindow;
    uint256 defaultClientShareBps;
    uint256 lateReleasePenaltyBps;
}

struct Milestone {
    MilestoneTerms terms;
    uint256 deliveredAt;
    uint256 disputedAt;
    MilestoneState state;
}

struct SettlementProposal {
    uint256 clientShareBps;
    bool exists;
    bool accepted;
}
