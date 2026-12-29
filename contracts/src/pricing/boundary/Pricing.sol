// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {PricingLogic} from "../control/PricingLogic.sol";
import {PaymentMethod} from "../entity/PricingData.sol";

/// @title Pricing
/// @notice Standalone pricing calculator for the portfolio.
/// @dev Frontend queries this to compute the amount before creating a milestone.
contract Pricing is PricingLogic {
    constructor() {
        // Default tiers
        _addTier(1, 200);   // 2% discount after 1 completed milestone
        _addTier(5, 500);   // 5% after 5
        _addTier(10, 1000); // 10% after 10
    }

    function addTier(uint256 minCompleted, uint256 discountBps) external {
        _addTier(minCompleted, discountBps);
    }

    function calculateAmount(
        uint256 baseAmount,
        uint256 completedMilestones,
        PaymentMethod method
    ) external view returns (uint256) {
        return _calculateAmount(baseAmount, completedMilestones, method);
    }
}
