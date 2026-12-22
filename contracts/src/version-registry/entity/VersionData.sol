// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @title VersionData
/// @notice Domain entity: a frontend version.
struct Version {
    string manifestId;
    bytes32 descriptorHash;
    uint256 publishedAt;
}
