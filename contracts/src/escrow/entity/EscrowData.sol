// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @notice Custom errors for the escrow bounded context.
error NotClient();
error NotBeneficiary();
error MilestoneAlreadyReleased();
error MilestoneOutOfBounds();
error InsufficientDeposit();
error RefundNotAvailable();

/// @notice A milestone in an escrow agreement.
struct Milestone {
    uint256 amount;
    bool released;
}
