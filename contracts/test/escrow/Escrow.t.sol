// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {Escrow} from "../../src/escrow/boundary/Escrow.sol";
import {
    NotClient,
    NotBeneficiary,
    MilestoneAlreadyReleased,
    MilestoneNotDelivered,
    DeliveryDeadlinePassed,
    ReleaseWindowClosed,
    DisputeWindowClosed,
    NoDispute,
    InvalidShare
} from "../../src/escrow/entity/EscrowData.sol";
import {MilestoneState} from "../../src/escrow/entity/EscrowData.sol";

contract EscrowTest is Test {
    Escrow internal escrow;
    address internal client = address(0xC1);
    address internal beneficiary = address(0xB1);
    address internal stranger = address(0x51);

    receive() external payable {}

    function setUp() public {
        escrow = new Escrow(client, beneficiary);
        vm.deal(client, 100 ether);
        vm.deal(beneficiary, 1 ether);
    }

    function _depositAndAddMilestone() internal returns (uint256 index) {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        vm.prank(client);
        escrow.addMilestone(1 ether, block.timestamp + 7 days);
        return 0;
    }

    // --- Happy path ---

    function test_Deposit() public {
        vm.prank(client);
        escrow.deposit{value: 10 ether}();
        assertEq(escrow.totalDeposited(), 10 ether);
    }

    function test_AddMilestone() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        vm.prank(client);
        escrow.addMilestone(1 ether, block.timestamp + 7 days);
        assertEq(escrow.milestoneCount(), 1);
        assertEq(escrow.getMilestone(0).amount, 1 ether);
        assertEq(uint8(escrow.getMilestone(0).state), uint8(MilestoneState.Pending));
    }

    function test_DeliverRelease() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.releaseMilestone(0);
        assertEq(beneficiary.balance, 2 ether); // 1 initial + 1 released
        assertEq(uint8(escrow.getMilestone(0).state), uint8(MilestoneState.Released));
    }

    // --- Release window / claim ---

    function test_ClaimAfterReleaseWindow() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.warp(block.timestamp + 7 days + 1);
        vm.prank(beneficiary);
        escrow.claimMilestone(0);
        assertEq(beneficiary.balance, 2 ether);
    }

    function test_Revert_ClaimBeforeReleaseWindow() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(beneficiary);
        vm.expectRevert(ReleaseWindowClosed.selector);
        escrow.claimMilestone(0);
    }

    // --- Dispute ---

    function test_DisputeAndAcceptSettlement() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.disputeMilestone(0);
        vm.prank(client);
        escrow.proposeSettlement(0, 6000); // client gets 60%, beneficiary 40%
        vm.prank(beneficiary);
        escrow.acceptSettlement(0);
        // client balance: 100 - 1 (deposit) + 0.6 (settlement) = 99.6
        // beneficiary: 1 + 0.4 = 1.4
        assertEq(client.balance, 100 ether - 1 ether + 0.6 ether);
        assertEq(beneficiary.balance, 1 ether + 0.4 ether);
    }

    function test_DisputeTimeoutDefaultSplit() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.disputeMilestone(0);
        vm.warp(block.timestamp + 14 days + 1);
        escrow.finalizeDispute(0);
        // 50/50 default
        assertEq(client.balance, 100 ether - 0.5 ether);
        assertEq(beneficiary.balance, 1 ether + 0.5 ether);
    }

    function test_Revert_FinalizeBeforeDisputeWindow() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.disputeMilestone(0);
        vm.expectRevert(DisputeWindowClosed.selector);
        escrow.finalizeDispute(0);
    }

    // --- Refund ---

    function test_RefundAfterDeliveryDeadline() public {
        _depositAndAddMilestone();
        vm.warp(block.timestamp + 7 days + 1);
        vm.prank(client);
        escrow.refundMilestone(0);
        assertEq(client.balance, 100 ether); // full refund
        assertEq(uint8(escrow.getMilestone(0).state), uint8(MilestoneState.Refunded));
    }

    function test_Revert_RefundBeforeDeadline() public {
        _depositAndAddMilestone();
        vm.prank(client);
        vm.expectRevert(DeliveryDeadlinePassed.selector);
        escrow.refundMilestone(0);
    }

    // --- Access control ---

    function test_Revert_DepositNotClient() public {
        vm.deal(stranger, 1 ether);
        vm.prank(stranger);
        vm.expectRevert(NotClient.selector);
        escrow.deposit{value: 1 ether}();
    }

    function test_Revert_MarkDeliveredNotBeneficiary() public {
        _depositAndAddMilestone();
        vm.prank(stranger);
        vm.expectRevert(NotBeneficiary.selector);
        escrow.markDelivered(0);
    }

    function test_Revert_ReleaseTwice() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.releaseMilestone(0);
        vm.prank(client);
        vm.expectRevert(MilestoneAlreadyReleased.selector);
        escrow.releaseMilestone(0);
    }

    function test_Revert_InvalidShare() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.disputeMilestone(0);
        vm.prank(client);
        vm.expectRevert(InvalidShare.selector);
        escrow.proposeSettlement(0, 10001);
    }
}
