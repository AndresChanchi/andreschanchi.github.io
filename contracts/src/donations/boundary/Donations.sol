// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {DonationsLogic} from "../control/DonationsLogic.sol";

/// @title Donations
/// @notice Accept donations with optional messages.
contract Donations is DonationsLogic {
    constructor() {
        owner = msg.sender;
    }

    function donate(string calldata message) external payable {
        _donate(message);
    }

    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        (bool ok, ) = payable(owner).call{value: balance}("");
        require(ok, "withdraw failed");
    }
}
