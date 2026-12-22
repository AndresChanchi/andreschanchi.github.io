// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @title Errors
/// @notice Custom errors for the version-registry bounded context.
/// @dev Cheaper than require-strings; ABI-encoded as 4-byte selectors.
error NotOwner();
error IndexOutOfBounds();
error ZeroAddress();

/// @title VersionData
/// @notice Domain entity: a frontend version.
struct Version {
    string manifestId;
    bytes32 descriptorHash;
    uint256 publishedAt;
}
