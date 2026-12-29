// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {EscrowLogic} from "../control/EscrowLogic.sol";
import {MilestoneTerms} from "../entity/EscrowData.sol";

/// @title Escrow
/// @notice Milestone-based escrow for freelance payments.
/// @dev Terms per milestone (amount, deadline, grace, penalty, windows, split)
///      negotiated off-chain. Deterministic execution on-chain.
///      Dispute resolution: mutual settlement or timeout default split.
contract Escrow is EscrowLogic {
    constructor(address _client, address _beneficiary) {
        client = _client;
        beneficiary = _beneficiary;
    }

    function deposit() external payable onlyClient {
        _deposit();
    }

    function addMilestone(MilestoneTerms calldata terms) external onlyClient {
        _addMilestone(terms);
    }

    function proposeAmountAmendment(uint256 index, uint256 newAmount) external onlyClient {
        _proposeAmountAmendment(index, newAmount);
    }

    function acceptAmountAmendment(uint256 index) external onlyBeneficiary {
        _acceptAmountAmendment(index);
    }

    function rejectAmountAmendment(uint256 index) external onlyBeneficiary {
        _rejectAmountAmendment(index);
    }

    function amendDeadline(uint256 index, uint256 newDeadline) external onlyClient {
        _amendDeadline(index, newDeadline);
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

    /// @notice Refund a Pending milestone after deadline. Anyone can call.
    function refundMilestone(uint256 index) external {
        _refundMilestone(index);
    }

    receive() external payable {
        revert("use deposit()");
    }
}
