// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {Version} from "../entity/VersionData.sol";

/// @title VersionRegistryLogic
/// @notice Domain logic: history management and active version.
abstract contract VersionRegistryLogic {
    Version[] internal _versions;
    uint256 internal _activeIndex;

    event VersionPublished(uint256 indexed index, string manifestId, bytes32 descriptorHash);

    function _publish(string memory manifestId, bytes32 descriptorHash) internal {
        _versions.push(Version(manifestId, descriptorHash, block.timestamp));
        _activeIndex = _versions.length - 1;
        emit VersionPublished(_activeIndex, manifestId, descriptorHash);
    }

    function _rollback(uint256 index) internal {
        require(index < _versions.length, "index out of bounds");
        _activeIndex = index;
    }

    function _getActive() internal view returns (string memory) {
        return _versions[_activeIndex].manifestId;
    }

    function _getVersion(uint256 index) internal view returns (string memory) {
        return _versions[index].manifestId;
    }
}
