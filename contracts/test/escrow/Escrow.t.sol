// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {Escrow} from "../../src/escrow/boundary/Escrow.sol";
import {NotClient, MilestoneAlreadyReleased} from "../../src/escrow/entity/EscrowData.sol";

contract EscrowTest is Test {
    Escrow internal escrow;
    address internal client = address(0xC1);
    address internal beneficiary = address(0xB1);
    address internal stranger = address(0x51);

    function setUp() public {
        escrow = new Escrow(client, beneficiary);
        vm.deal(client, 100 ether);
    }

    function test_Deposit() public {
        vm.prank(client);
        escrow.deposit{value: 10 ether}();
        assertEq(escrow.totalDeposited(), 10 ether);
    }

    function test_AddMilestone() public {
        vm.prank(client);
        escrow.addMilestone(1 ether);
        assertEq(escrow.milestoneCount(), 1);
        assertEq(escrow.getMilestone(0).amount, 1 ether);
    }

    function test_ReleaseMilestone() public {
        vm.prank(client);
        escrow.deposit{value: 2 ether}();
        vm.prank(client);
        escrow.addMilestone(1 ether);
        vm.prank(client);
        escrow.releaseMilestone(0);
        assertTrue(escrow.getMilestone(0).released);
        assertEq(beneficiary.balance, 1 ether);
    }

    function test_Revert_ReleaseNotClient() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        vm.prank(client);
        escrow.addMilestone(1 ether);
        vm.prank(stranger);
        vm.expectRevert(NotClient.selector);
        escrow.releaseMilestone(0);
    }

    function test_Revert_ReleaseTwice() public {
        vm.prank(client);
        escrow.deposit{value: 2 ether}();
        vm.prank(client);
        escrow.addMilestone(1 ether);
        vm.prank(client);
        escrow.releaseMilestone(0);
        vm.prank(client);
        vm.expectRevert(MilestoneAlreadyReleased.selector);
        escrow.releaseMilestone(0);
    }

    function test_Refund() public {
        vm.prank(client);
        escrow.deposit{value: 2 ether}();
        vm.prank(client);
        escrow.refund();
        assertEq(escrow.totalDeposited(), 0);
    }
}
