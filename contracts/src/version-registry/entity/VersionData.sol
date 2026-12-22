// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @notice Custom errors for the version-registry bounded context.
/// @notice Custom errors for the version-registry bounded context.
error NotOwner();
error IndexOutOfBounds();
error ZeroAddress();
error NotPendingOwner();
error NoPendingOwner();
error EmptyManifestId();
error ZeroDescriptorHash();
error TooManyVersions();

/// @title VersionData
/// @notice Domain entity: a frontend version.
struct Version {
    string manifestId;
    bytes32 descriptorHash;
    uint256 publishedAt;
}
