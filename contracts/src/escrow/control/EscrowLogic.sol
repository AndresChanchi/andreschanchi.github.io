// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {ReentrancyGuard} from "../../shared/ReentrancyGuard.sol";
import {
    Milestone,
    SettlementProposal,
    MilestoneState,
    NotClient,
    NotBeneficiary,
    MilestoneAlreadyReleased,
    MilestoneAlreadyRefunded,
    MilestoneNotDelivered,
    MilestoneOutOfBounds,
    DeliveryDeadlinePassed,
    ReleaseWindowClosed,
    DisputeWindowClosed,
    NoDispute,
    InvalidShare,
    InsufficientDeposit,
    TransferFailed
} from "../entity/EscrowData.sol";

/// @title EscrowLogic
/// @notice Domain logic for milestone-based escrow with deterministic dispute resolution.
/// @dev No third-party arbitrator. Disputes resolve via:
///      1. Mutual agreement (client proposes, beneficiary accepts)
///      2. Timeout default (50/50 split after disputeWindow)
abstract contract EscrowLogic is ReentrancyGuard {
    address public immutable client;
    address public immutable beneficiary;

    uint256 public constant RELEASE_WINDOW = 7 days;
    uint256 public constant DISPUTE_WINDOW = 14 days;
    uint256 public constant DEFAULT_CLIENT_SHARE_BPS = 5000; // 50/50

    uint256 public totalDeposited;
    uint256 public totalReleased;
    uint256 public totalRefunded;

    Milestone[] internal _milestones;
    SettlementProposal[] internal _proposals;

    event Deposited(address indexed from, uint256 amount);
    event MilestoneAdded(uint256 indexed index, uint256 amount, uint256 deliveryDeadline);
    event Delivered(uint256 indexed index, uint256 deliveredAt);
    event MilestoneReleased(uint256 indexed index, uint256 amount);
    event MilestoneRefunded(uint256 indexed index, uint256 amount);
    event DisputeRaised(uint256 indexed index, uint256 disputedAt);
    event SettlementProposed(uint256 indexed index, uint256 clientShareBps);
    event SettlementAccepted(uint256 indexed index, uint256 clientShareBps);
    event DisputeFinalized(uint256 indexed index, uint256 clientShareBps);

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

    function _addMilestone(uint256 amount, uint256 deliveryDeadline) internal {
        if (deliveryDeadline <= block.timestamp) revert DeliveryDeadlinePassed();
        _milestones.push(Milestone({
            amount: amount,
            deliveryDeadline: deliveryDeadline,
            deliveredAt: 0,
            disputedAt: 0,
            state: MilestoneState.Pending
        }));
        _proposals.push(SettlementProposal({clientShareBps: 0, exists: false, accepted: false}));
        emit MilestoneAdded(_milestones.length - 1, amount, deliveryDeadline);
    }

    function _markDelivered(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Pending) revert MilestoneNotDelivered();
        if (block.timestamp > m.deliveryDeadline) revert DeliveryDeadlinePassed();
        m.deliveredAt = block.timestamp;
        m.state = MilestoneState.Delivered;
        emit Delivered(index, block.timestamp);
    }

    function _releaseMilestone(uint256 index) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp > m.deliveredAt + RELEASE_WINDOW) revert ReleaseWindowClosed();

        m.state = MilestoneState.Released;
        totalReleased += m.amount;
        _pay(beneficiary, m.amount);
        emit MilestoneReleased(index, m.amount);
    }

    function _claimMilestone(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp <= m.deliveredAt + RELEASE_WINDOW) revert ReleaseWindowClosed();

        m.state = MilestoneState.Released;
        totalReleased += m.amount;
        _pay(beneficiary, m.amount);
        emit MilestoneReleased(index, m.amount);
    }

    function _disputeMilestone(uint256 index) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp > m.deliveredAt + RELEASE_WINDOW) revert ReleaseWindowClosed();

        m.state = MilestoneState.Disputed;
        m.disputedAt = block.timestamp;
        emit DisputeRaised(index, block.timestamp);
    }

    function _proposeSettlement(uint256 index, uint256 clientShareBps) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Disputed) revert NoDispute();
        if (clientShareBps > 10000) revert InvalidShare();

        _proposals[index] = SettlementProposal({
            clientShareBps: clientShareBps,
            exists: true,
            accepted: false
        });
        emit SettlementProposed(index, clientShareBps);
    }

    function _acceptSettlement(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Disputed) revert NoDispute();
        SettlementProposal storage p = _proposals[index];
        if (!p.exists) revert NoDispute();

        p.accepted = true;
        _finalizeDispute(index, p.clientShareBps);
        emit SettlementAccepted(index, p.clientShareBps);
    }

    function _finalizeDispute(uint256 index) internal {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Disputed) revert NoDispute();
        if (block.timestamp <= m.disputedAt + DISPUTE_WINDOW) revert DisputeWindowClosed();

        _finalizeDispute(index, DEFAULT_CLIENT_SHARE_BPS);
    }

    function _finalizeDispute(uint256 index, uint256 clientShareBps) internal {
        Milestone storage m = _milestones[index];
        uint256 clientAmount = (m.amount * clientShareBps) / 10000;
        uint256 beneficiaryAmount = m.amount - clientAmount;

        m.state = MilestoneState.Released; // terminal state; funds distributed
        totalReleased += beneficiaryAmount;
        totalRefunded += clientAmount;

        if (clientAmount > 0) _pay(client, clientAmount);
        if (beneficiaryAmount > 0) _pay(beneficiary, beneficiaryAmount);
    }

    function _refundMilestone(uint256 index) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Pending) revert MilestoneNotDelivered();
        if (block.timestamp <= m.deliveryDeadline) revert DeliveryDeadlinePassed();

        m.state = MilestoneState.Refunded;
        totalRefunded += m.amount;
        _pay(client, m.amount);
        emit MilestoneRefunded(index, m.amount);
    }

    function _pay(address to, uint256 amount) internal {
        (bool ok, ) = payable(to).call{value: amount}("");
        if (!ok) revert TransferFailed();
    }

    function _requireIndex(uint256 index) internal view {
        if (index >= _milestones.length) revert MilestoneOutOfBounds();
    }

    // ─── Views ──────────────────────────────────────────────────────────────

    function milestoneCount() external view returns (uint256) {
        return _milestones.length;
    }

    function getMilestone(uint256 index) external view returns (Milestone memory) {
        _requireIndex(index);
        return _milestones[index];
    }

    function getProposal(uint256 index) external view returns (SettlementProposal memory) {
        _requireIndex(index);
        return _proposals[index];
    }
}
