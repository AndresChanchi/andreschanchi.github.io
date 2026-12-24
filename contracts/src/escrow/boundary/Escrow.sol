// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {EscrowLogic} from "../control/EscrowLogic.sol";

/// @title Escrow
/// @notice Milestone-based escrow for freelance payments.
contract Escrow is EscrowLogic {
    constructor(address _client, address _beneficiary) {
        client = _client;
        beneficiary = _beneficiary;
    }

    function deposit() external payable {
        _deposit();
    }

    function addMilestone(uint256 amount) external onlyClient {
        _addMilestone(amount);
    }

    function releaseMilestone(uint256 index) external onlyClient {
        _releaseMilestone(index);
    }

    function refund() external onlyClient {
        _refund();
    }
}
