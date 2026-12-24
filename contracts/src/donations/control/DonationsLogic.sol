// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {Donation, NotOwner} from "../entity/DonationsData.sol";

/// @title DonationsLogic
/// @notice Domain logic for accepting donations.
abstract contract DonationsLogic {
    address public owner;
    Donation[] internal _donations;
    uint256 public totalReceived;

    event DonationReceived(address indexed donor, uint256 amount, string message);

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    function _donate(string memory message) internal {
        _donations.push(Donation(msg.sender, msg.value, message, block.timestamp));
        totalReceived += msg.value;
        emit DonationReceived(msg.sender, msg.value, message);
    }

    function donationCount() external view returns (uint256) {
        return _donations.length;
    }

    function getDonation(uint256 index) external view returns (Donation memory) {
        return _donations[index];
    }
}
