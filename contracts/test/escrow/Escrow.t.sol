// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {Escrow} from "../../src/escrow/boundary/Escrow.sol";
import {
    MilestoneTerms,
    MilestoneState,
    NotClient,
    NotBeneficiary,
    MilestoneAlreadyReleased,
    MilestoneNotDelivered,
    MilestoneNotPending,
    DeliveryDeadlinePassed,
    ReleaseWindowClosed,
    DisputeWindowClosed,
    InvalidShare,
    InvalidDeadline
} from "../../src/escrow/entity/EscrowData.sol";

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

    function _defaultTerms() internal view returns (MilestoneTerms memory) {
        return MilestoneTerms({
            amount: 1 ether,
            deliveryDeadline: block.timestamp + 7 days,
            gracePeriod: 0,
            latePenaltyBps: 0,
            releaseWindow: 7 days,
            disputeWindow: 14 days,
            defaultClientShareBps: 5000
        });
    }

    function _depositAndAddMilestone() internal returns (uint256) {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        vm.prank(client);
        escrow.addMilestone(_defaultTerms());
        return 0;
    }

    // --- Happy path ---

    function test_Deposit() public {
        vm.prank(client);
        escrow.deposit{value: 10 ether}();
        assertEq(escrow.totalDeposited(), 10 ether);
    }

    function test_AddMilestone() public {
        _depositAndAddMilestone();
        assertEq(escrow.milestoneCount(), 1);
        assertEq(escrow.getMilestone(0).terms.amount, 1 ether);
        assertEq(uint8(escrow.getMilestone(0).state), uint8(MilestoneState.Pending));
    }

    function test_DeliverRelease() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.releaseMilestone(0);
        assertEq(beneficiary.balance, 2 ether);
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
        escrow.proposeSettlement(0, 6000);
        vm.prank(beneficiary);
        escrow.acceptSettlement(0);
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
        assertEq(client.balance, 100 ether);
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

    // --- Flexible terms tests ---

    function test_CustomReleaseWindow() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.releaseWindow = 3 days;
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.warp(block.timestamp + 3 days + 1);
        vm.prank(beneficiary);
        escrow.claimMilestone(0);
        assertEq(beneficiary.balance, 2 ether);
    }

    function test_CustomDefaultSplit() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.defaultClientShareBps = 3000; // 30% client / 70% beneficiary
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        escrow.disputeMilestone(0);
        vm.warp(block.timestamp + 14 days + 1);
        escrow.finalizeDispute(0);

        // client: 100 - 1 + 0.3 = 99.3; beneficiary: 1 + 0.7 = 1.7
        assertEq(client.balance, 100 ether - 1 ether + 0.3 ether);
        assertEq(beneficiary.balance, 1 ether + 0.7 ether);
    }

    function test_LateDeliveryWithPenalty() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.gracePeriod = 3 days;
        terms.latePenaltyBps = 1000; // 10% penalty
        vm.prank(client);
        escrow.addMilestone(terms);

        // Deliver 2 days late (within grace)
        vm.warp(block.timestamp + 7 days + 2 days);
        vm.prank(beneficiary);
        escrow.markDelivered(0);

        assertEq(escrow.effectiveAmount(0), 0.9 ether);

        vm.prank(client);
        escrow.releaseMilestone(0);
        // Beneficiary: 1 + 0.9 = 1.9; client: 100 - 1 + 0.1 = 99.1
        assertEq(beneficiary.balance, 1 ether + 0.9 ether);
        assertEq(client.balance, 100 ether - 1 ether + 0.1 ether);
    }

    function test_Revert_DeliverPastGracePeriod() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.gracePeriod = 3 days;
        terms.latePenaltyBps = 1000;
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.warp(block.timestamp + 7 days + 3 days + 1);
        vm.prank(beneficiary);
        vm.expectRevert(DeliveryDeadlinePassed.selector);
        escrow.markDelivered(0);
    }

    function test_AmendDeadline() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        vm.prank(client);
        escrow.addMilestone(terms);

        uint256 newDeadline = terms.deliveryDeadline + 14 days;
        vm.prank(client);
        escrow.amendDeadline(0, newDeadline);
        assertEq(escrow.getMilestone(0).terms.deliveryDeadline, newDeadline);

        // Beneficiary can deliver within extended deadline
        vm.warp(block.timestamp + 20 days);
        vm.prank(beneficiary);
        escrow.markDelivered(0);
    }

    function test_Revert_AmendShortenDeadline() public {
        _depositAndAddMilestone();
        uint256 currentDeadline = escrow.getMilestone(0).terms.deliveryDeadline;
        vm.prank(client);
        vm.expectRevert(InvalidDeadline.selector);
        escrow.amendDeadline(0, currentDeadline - 1 days);
    }

    function test_Revert_AmendAfterDelivery() public {
        _depositAndAddMilestone();
        vm.prank(beneficiary);
        escrow.markDelivered(0);
        vm.prank(client);
        vm.expectRevert(MilestoneNotPending.selector);
        escrow.amendDeadline(0, block.timestamp + 30 days);
    }

    function test_AutoRefundByAnyone() public {
        _depositAndAddMilestone();
        vm.warp(block.timestamp + 7 days + 1);
        // Stranger can trigger refund after deadline
        vm.prank(stranger);
        escrow.refundMilestone(0);
        // Refund goes to client (not stranger)
        assertEq(client.balance, 100 ether);
        assertEq(uint8(escrow.getMilestone(0).state), uint8(MilestoneState.Refunded));
    }

    function test_LateReleasePenalty() public {
        vm.prank(client);
        escrow.deposit{value: 1 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.releaseWindow = 1 days;
        terms.lateReleasePenaltyBps = 500; // 5%
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.prank(beneficiary);
        escrow.markDelivered(0);

        // Client doesn't release; beneficiary claims after window
        vm.warp(block.timestamp + 1 days + 1);
        vm.prank(beneficiary);
        escrow.claimMilestone(0);

        // Beneficiary gets 0.95, client gets 0.05
        assertEq(beneficiary.balance, 1 ether + 0.95 ether);
        assertEq(client.balance, 100 ether - 1 ether + 0.05 ether);
    }

    function test_AmountAmendment() public {
        vm.prank(client);
        escrow.deposit{value: 2 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.amount = 2 ether;
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.prank(client);
        escrow.proposeAmountAmendment(0, 1 ether);

        vm.prank(beneficiary);
        escrow.acceptAmountAmendment(0);

        assertEq(escrow.getMilestone(0).terms.amount, 1 ether);
    }

    function test_Revert_AmendmentNotAccepted() public {
        vm.prank(client);
        escrow.deposit{value: 2 ether}();
        MilestoneTerms memory terms = _defaultTerms();
        terms.amount = 2 ether;
        vm.prank(client);
        escrow.addMilestone(terms);

        vm.prank(client);
        escrow.proposeAmountAmendment(0, 1 ether);

        vm.prank(beneficiary);
        vm.expectRevert(AmendmentNotPending.selector);
        escrow.acceptAmountAmendment(0);
    }
}
