// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @notice Custom errors for the escrow bounded context.
error NotClient();
error NotBeneficiary();
error MilestoneAlreadyReleased();
error MilestoneAlreadyRefunded();
error MilestoneNotDelivered();
error MilestoneOutOfBounds();
error DeliveryDeadlinePassed();
error ReleaseWindowClosed();
error DisputeWindowClosed();
error NoDispute();
error InvalidShare();
error InsufficientDeposit();
error TransferFailed();
error Reentrancy();

/// @notice Milestone lifecycle states.
/// @dev Pending -> Delivered -> Released (happy path)
///      Pending -> Refunded (beneficiary missed delivery deadline)
///      Delivered -> Disputed -> Released/Refunded (via settlement or timeout split)
enum MilestoneState {
    Pending,
    Delivered,
    Released,
    Disputed,
    Refunded
}

/// @notice A milestone in an escrow agreement.
struct Milestone {
    uint256 amount;
    uint256 deliveryDeadline;
    uint256 deliveredAt;
    uint256 disputedAt;
    MilestoneState state;
}

/// @notice A proposed dispute settlement (client share in bps).
struct SettlementProposal {
    uint256 clientShareBps;
    bool exists;
    bool accepted;
}
