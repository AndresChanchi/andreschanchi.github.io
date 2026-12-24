// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {EscrowLogic} from "../control/EscrowLogic.sol";

/// @title Escrow
/// @notice Milestone-based escrow for freelance payments.
/// @dev Client deposits, defines milestones, releases. Beneficiary marks delivered
///      and can claim after release window. Client can dispute; settlement is
///      deterministic (mutual agreement or 50/50 after dispute window).
contract Escrow is EscrowLogic {
    constructor(address _client, address _beneficiary) {
        client = _client;
        beneficiary = _beneficiary;
    }

    function deposit() external payable onlyClient {
        _deposit();
    }

    function addMilestone(uint256 amount, uint256 deliveryDeadline) external onlyClient {
        _addMilestone(amount, deliveryDeadline);
    }

    function markDelivered(uint256 index) external onlyBeneficiary {
        _markDelivered(index);
    }

    function releaseMilestone(uint256 index) external onlyClient {
        _releaseMilestone(index);
    }

    function claimMilestone(uint256 index) external onlyBeneficiary {
        _claimMilestone(index);
    }

    function disputeMilestone(uint256 index) external onlyClient {
        _disputeMilestone(index);
    }

    function proposeSettlement(uint256 index, uint256 clientShareBps) external onlyClient {
        _proposeSettlement(index, clientShareBps);
    }

    function acceptSettlement(uint256 index) external onlyBeneficiary {
        _acceptSettlement(index);
    }

    function finalizeDispute(uint256 index) external {
        _finalizeDispute(index);
    }

    function refundMilestone(uint256 index) external onlyClient {
        _refundMilestone(index);
    }

    receive() external payable {
        // Only accept funds from deposit() (msg.value handled there).
        // Direct sends revert to prevent accidental funding.
        revert("use deposit()");
    }
}
