// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {Donations} from "../../src/donations/boundary/Donations.sol";
import {NotOwner} from "../../src/donations/entity/DonationsData.sol";

contract DonationsTest is Test {
    receive() external payable {}
    Donations internal donations;
    address internal donor = address(0xD1);
    address internal stranger = address(0x51);

    function setUp() public {
        donations = new Donations();
        vm.deal(donor, 10 ether);
    }

    function test_Donate() public {
        vm.prank(donor);
        donations.donate{value: 1 ether}("keep building");
        assertEq(donations.donationCount(), 1);
        assertEq(donations.totalReceived(), 1 ether);
        assertEq(donations.getDonation(0).message, "keep building");
    }

    function test_Withdraw() public {
        vm.prank(donor);
        donations.donate{value: 1 ether}("");
        uint256 before = address(this).balance;
        donations.withdraw();
        assertEq(address(donations).balance, 0);
    }

    function test_Revert_WithdrawNotOwner() public {
        vm.prank(stranger);
        vm.expectRevert(NotOwner.selector);
        donations.withdraw();
    }
}
