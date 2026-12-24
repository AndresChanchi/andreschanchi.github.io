// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @notice Custom errors for the donations bounded context.
error NotOwner();

/// @notice A donation record.
struct Donation {
    address donor;
    uint256 amount;
    string message;
    uint256 timestamp;
}
