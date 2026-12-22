// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {Version, NotOwner, IndexOutOfBounds, EmptyManifestId, ZeroDescriptorHash, TooManyVersions} from "../entity/VersionData.sol";

/// @title VersionRegistryLogic
/// @notice Domain logic: history management and active version.
abstract contract VersionRegistryLogic {
    uint256 public constant MAX_VERSIONS = 1000;
    Version[] internal _versions;
    uint256 internal _activeIndex;

    event VersionPublished(uint256 indexed index, bytes32 indexed manifestIdHash, bytes32 descriptorHash);
    event RollbackPerformed(uint256 indexed fromIndex, uint256 indexed toIndex);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    function _publish(string memory manifestId, bytes32 descriptorHash) internal {
        if (_versions.length >= MAX_VERSIONS) revert TooManyVersions();
        if (bytes(manifestId).length == 0) revert EmptyManifestId();
        if (descriptorHash == bytes32(0)) revert ZeroDescriptorHash();
        _versions.push(Version(manifestId, descriptorHash, block.timestamp));
        _activeIndex = _versions.length - 1;
        emit VersionPublished(_activeIndex, keccak256(bytes(manifestId)), descriptorHash);
    }

    function _rollback(uint256 index) internal {
        if (index >= _versions.length) revert IndexOutOfBounds();
        uint256 from = _activeIndex;
        _activeIndex = index;
        emit RollbackPerformed(from, index);
    }

    function _getActive() internal view returns (string memory) {
        return _versions[_activeIndex].manifestId;
    }

    function _getVersion(uint256 index) internal view returns (string memory) {
        if (index >= _versions.length) revert IndexOutOfBounds();
        return _versions[index].manifestId;
    }
}
