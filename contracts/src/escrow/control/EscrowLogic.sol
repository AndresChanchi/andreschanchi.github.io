// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {Milestone, NotClient, NotBeneficiary, MilestoneAlreadyReleased, MilestoneOutOfBounds} from "../entity/EscrowData.sol";

/// @title EscrowLogic
/// @notice Domain logic for milestone-based escrow.
abstract contract EscrowLogic {
    address public client;
    address public beneficiary;
    uint256 public totalDeposited;
    uint256 public totalReleased;
    Milestone[] internal _milestones;

    event Deposited(address indexed from, uint256 amount);
    event MilestoneReleased(uint256 indexed index, uint256 amount);
    event Refunded(address indexed to, uint256 amount);

    modifier onlyClient() {
        if (msg.sender != client) revert NotClient();
        _;
    }

    modifier onlyBeneficiary() {
        if (msg.sender != beneficiary) revert NotBeneficiary();
        _;
    }

    function _deposit() internal {
        totalDeposited += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    function _addMilestone(uint256 amount) internal {
        _milestones.push(Milestone(amount, false));
    }

    function _releaseMilestone(uint256 index) internal {
        if (index >= _milestones.length) revert MilestoneOutOfBounds();
        Milestone storage m = _milestones[index];
        if (m.released) revert MilestoneAlreadyReleased();
        m.released = true;
        totalReleased += m.amount;
        (bool ok, ) = payable(beneficiary).call{value: m.amount}("");
        require(ok, "transfer failed");
        emit MilestoneReleased(index, m.amount);
    }

    function _refund() internal onlyClient {
        uint256 remaining = totalDeposited - totalReleased;
        totalDeposited = totalReleased;
        (bool ok, ) = payable(client).call{value: remaining}("");
        require(ok, "refund failed");
        emit Refunded(client, remaining);
    }

    function milestoneCount() external view returns (uint256) {
        return _milestones.length;
    }

    function getMilestone(uint256 index) external view returns (Milestone memory) {
        if (index >= _milestones.length) revert MilestoneOutOfBounds();
        return _milestones[index];
    }
}
