// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @notice A discount rule: minimum completed milestones -> discount bps.
struct DiscountTier {
    uint256 minCompleted;
    uint256 discountBps; // 0-10000
}

/// @notice Payment method enum for discount calculation.
enum PaymentMethod {
    Crypto,
    Fiat
}
