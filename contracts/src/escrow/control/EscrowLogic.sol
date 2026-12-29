// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {ReentrancyGuard} from "../../shared/ReentrancyGuard.sol";
import {
    Milestone,
    MilestoneTerms,
    SettlementProposal,
    MilestoneState,
    NotClient,
    NotBeneficiary,
    MilestoneAlreadyReleased,
    MilestoneAlreadyRefunded,
    MilestoneNotDelivered,
    MilestoneNotPending,
    MilestoneOutOfBounds,
    DeliveryDeadlinePassed,
    ReleaseWindowClosed,
    DisputeWindowClosed,
    NoDispute,
    InvalidShare,
    InvalidDeadline,
    InvalidGracePeriod,
    TransferFailed
} from "../entity/EscrowData.sol";

/// @title EscrowLogic
/// @notice Domain logic for milestone-based escrow with per-milestone terms.
/// @dev Negotiation happens off-chain; contract enforces deterministic execution.
abstract contract EscrowLogic is ReentrancyGuard {
    address public immutable client;
    address public immutable beneficiary;

    uint256 public totalDeposited;
    uint256 public totalReleased;
    uint256 public totalRefunded;

    Milestone[] internal _milestones;
    mapping(uint256 => uint256) internal _amendedAmounts; // index => newAmount (0 = none)
    SettlementProposal[] internal _proposals;

    event Deposited(address indexed from, uint256 amount);
    event MilestoneAdded(
        uint256 indexed index,
        uint256 amount,
        uint256 deliveryDeadline,
        uint256 gracePeriod,
        uint256 latePenaltyBps,
        uint256 releaseWindow,
        uint256 disputeWindow,
        uint256 defaultClientShareBps
    );
    event Delivered(uint256 indexed index, uint256 deliveredAt, uint256 effectiveAmount);
    event MilestoneReleased(uint256 indexed index, uint256 toBeneficiary, uint256 penaltyToClient);
    event LateReleasePenaltyApplied(uint256 indexed index, uint256 penalty);
    event MilestoneRefunded(uint256 indexed index, uint256 amount);
    event DisputeRaised(uint256 indexed index, uint256 disputedAt);
    event SettlementProposed(uint256 indexed index, uint256 clientShareBps);
    event SettlementAccepted(uint256 indexed index, uint256 clientShareBps);
    event DisputeFinalized(uint256 indexed index, uint256 clientShareBps);
    event DeadlineAmended(uint256 indexed index, uint256 newDeadline);
    event AmountAmended(uint256 indexed index, uint256 newAmount);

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

    function _addMilestone(MilestoneTerms memory terms) internal {
        if (terms.deliveryDeadline <= block.timestamp) revert DeliveryDeadlinePassed();
        if (terms.defaultClientShareBps > 10000) revert InvalidShare();
        if (terms.latePenaltyBps > 10000) revert InvalidShare();

        _milestones.push(Milestone({
            terms: terms,
            deliveredAt: 0,
            disputedAt: 0,
            state: MilestoneState.Pending
        }));
        _proposals.push(SettlementProposal({clientShareBps: 0, exists: false, accepted: false}));
        emit MilestoneAdded(
            _milestones.length - 1,
            terms.amount,
            terms.deliveryDeadline,
            terms.gracePeriod,
            terms.latePenaltyBps,
            terms.releaseWindow,
            terms.disputeWindow,
            terms.defaultClientShareBps
        );
    }

    
    function _proposeAmountAmendment(uint256 index, uint256 newAmount) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Pending) revert MilestoneNotPending();
        if (newAmount == 0 || newAmount == m.terms.amount) revert InvalidAmendment();
        _amendedAmounts[index] = newAmount;
        emit AmountAmended(index, newAmount);
    }

    function _acceptAmountAmendment(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        uint256 newAmount = _amendedAmounts[index];
        if (newAmount == 0) revert AmendmentNotPending();
        m.terms.amount = newAmount;
        _amendedAmounts[index] = 0;
        emit AmountAmended(index, newAmount);
    }

    function _rejectAmountAmendment(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        if (_amendedAmounts[index] == 0) revert AmendmentNotPending();
        _amendedAmounts[index] = 0;
    }

    function _amendDeadline(uint256 index, uint256 newDeadline) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Pending) revert MilestoneNotPending();
        if (newDeadline <= m.terms.deliveryDeadline) revert InvalidDeadline();
        m.terms.deliveryDeadline = newDeadline;
        emit DeadlineAmended(index, newDeadline);
    }

    function _markDelivered(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Pending) revert MilestoneNotDelivered();

        uint256 graceDeadline = m.terms.deliveryDeadline + m.terms.gracePeriod;
        if (block.timestamp > graceDeadline) revert DeliveryDeadlinePassed();

        m.deliveredAt = block.timestamp;
        m.state = MilestoneState.Delivered;

        uint256 effective = _effectiveAmount(index);
        emit Delivered(index, block.timestamp, effective);
    }

    /// @notice Effective amount considering late delivery penalty.
    function _effectiveAmount(uint256 index) internal view returns (uint256) {
        Milestone storage m = _milestones[index];
        if (m.deliveredAt <= m.terms.deliveryDeadline) {
            return m.terms.amount;
        }
        // Delivered in grace period: apply penalty
        uint256 penalty = (m.terms.amount * m.terms.latePenaltyBps) / 10000;
        return m.terms.amount - penalty;
    }

    function _releaseMilestone(uint256 index) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp > m.deliveredAt + m.terms.releaseWindow) revert ReleaseWindowClosed();

        uint256 effective = _effectiveAmount(index);
        uint256 penalty = m.terms.amount - effective;

        m.state = MilestoneState.Released;
        totalReleased += effective;
        _pay(beneficiary, effective);
        if (penalty > 0) {
            totalRefunded += penalty;
            _pay(client, penalty);
        }
        emit MilestoneReleased(index, effective, penalty);
    }

    function _claimMilestone(uint256 index) internal onlyBeneficiary {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp <= m.deliveredAt + m.terms.releaseWindow) revert ReleaseWindowClosed();

        uint256 effective = _effectiveAmount(index);
        uint256 latePenalty = (m.terms.amount * m.terms.lateReleasePenaltyBps) / 10000;
        uint256 beneficiaryAmount = effective - latePenalty;
        uint256 clientRefund = m.terms.amount - beneficiaryAmount;

        m.state = MilestoneState.Released;
        totalReleased += beneficiaryAmount;
        totalRefunded += clientRefund;
        _pay(beneficiary, beneficiaryAmount);
        _pay(client, clientRefund);
        if (latePenalty > 0) {
            emit LateReleasePenaltyApplied(index, latePenalty);
        }
        emit MilestoneReleased(index, beneficiaryAmount, clientRefund);
    }

    function _disputeMilestone(uint256 index) internal onlyClient {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state != MilestoneState.Delivered) revert MilestoneNotDelivered();
        if (block.timestamp > m.deliveredAt + m.terms.releaseWindow) revert ReleaseWindowClosed();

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
        if (block.timestamp <= m.disputedAt + m.terms.disputeWindow) revert DisputeWindowClosed();
        _finalizeDispute(index, m.terms.defaultClientShareBps);
    }

    function _finalizeDispute(uint256 index, uint256 clientShareBps) internal {
        Milestone storage m = _milestones[index];
        uint256 effective = _effectiveAmount(index);
        uint256 clientAmount = (effective * clientShareBps) / 10000;
        uint256 beneficiaryAmount = effective - clientAmount;
        // Penalty (if any) also goes to client
        uint256 penalty = m.terms.amount - effective;
        clientAmount += penalty;

        m.state = MilestoneState.Released;
        totalReleased += beneficiaryAmount;
        totalRefunded += clientAmount;

        if (clientAmount > 0) _pay(client, clientAmount);
        if (beneficiaryAmount > 0) _pay(beneficiary, beneficiaryAmount);
        emit DisputeFinalized(index, clientShareBps);
    }

    /// @notice Refund a milestone if beneficiary failed to deliver before deadline.
    /// @dev Callable by anyone after deliveryDeadline + gracePeriod.
    function _refundMilestone(uint256 index) internal {
        _requireIndex(index);
        Milestone storage m = _milestones[index];
        if (m.state == MilestoneState.Released) revert MilestoneAlreadyReleased();
        if (m.state == MilestoneState.Refunded) revert MilestoneAlreadyRefunded();
        if (m.state != MilestoneState.Pending) revert MilestoneNotDelivered();

        uint256 graceDeadline = m.terms.deliveryDeadline + m.terms.gracePeriod;
        if (block.timestamp <= graceDeadline) revert DeliveryDeadlinePassed();

        m.state = MilestoneState.Refunded;
        totalRefunded += m.terms.amount;
        _pay(client, m.terms.amount);
        emit MilestoneRefunded(index, m.terms.amount);
    }

    function _pay(address to, uint256 amount) internal {
        (bool ok, ) = payable(to).call{value: amount}("");
        if (!ok) revert TransferFailed();
    }

    function _requireIndex(uint256 index) internal view {
        if (index >= _milestones.length) revert MilestoneOutOfBounds();
    }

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

    function effectiveAmount(uint256 index) external view returns (uint256) {
        _requireIndex(index);
        return _effectiveAmount(index);
    }
}
