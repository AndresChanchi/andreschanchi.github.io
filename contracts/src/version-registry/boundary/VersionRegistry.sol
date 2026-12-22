// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {VersionRegistryLogic} from "../control/VersionRegistryLogic.sol";
import {NotOwner, ZeroAddress} from "../entity/VersionData.sol";

/// @title VersionRegistry
/// @notice Public API of the frontend version registry.
contract VersionRegistry is VersionRegistryLogic {
    address public owner;

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    function publishVersion(string memory manifestId, bytes32 descriptorHash) external onlyOwner {
        _publish(manifestId, descriptorHash);
    }

    function rollbackTo(uint256 index) external onlyOwner {
        _rollback(index);
    }

    function getActiveVersion() external view returns (string memory) {
        return _getActive();
    }

    function getVersion(uint256 index) external view returns (string memory) {
        return _getVersion(index);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        address previous = owner;
        owner = newOwner;
        emit OwnershipTransferred(previous, newOwner);
    }
}
