// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {VersionRegistryLogic} from "../control/VersionRegistryLogic.sol";
import {NotOwner, ZeroAddress, NotPendingOwner, NoPendingOwner} from "../entity/VersionData.sol";

/// @title VersionRegistry
/// @notice Public API of the frontend version registry.
contract VersionRegistry is VersionRegistryLogic {
    address public owner;
    address public pendingOwner;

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

    /// @notice Step 1 of two-step ownership transfer. Sets the pending owner.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        pendingOwner = newOwner;
        emit OwnershipTransferStarted(owner, newOwner);
    }

    /// @notice Step 2: pending owner accepts ownership.
    function acceptOwnership() external {
        if (pendingOwner == address(0)) revert NoPendingOwner();
        if (msg.sender != pendingOwner) revert NotPendingOwner();
        address previous = owner;
        owner = pendingOwner;
        pendingOwner = address(0);
        emit OwnershipTransferred(previous, owner);
    }
}
