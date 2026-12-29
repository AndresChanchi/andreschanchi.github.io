// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import {DiscountTier, PaymentMethod} from "../entity/PricingData.sol";

/// @title PricingLogic
/// @notice Domain logic for pricing tiers and discounts.
abstract contract PricingLogic {
    DiscountTier[] internal _tiers;
    uint256 public constant CRYPTO_DISCOUNT_BPS = 500; // 5% for crypto
    uint256 public constant FIAT_SURCHARGE_BPS = 1000; // 10% for fiat

    event TierAdded(uint256 minCompleted, uint256 discountBps);

    function _addTier(uint256 minCompleted, uint256 discountBps) internal {
        _tiers.push(DiscountTier(minCompleted, discountBps));
        emit TierAdded(minCompleted, discountBps);
    }

    /// @notice Calculate final amount given base price, completed milestones, and payment method.
    function _calculateAmount(
        uint256 baseAmount,
        uint256 completedMilestones,
        PaymentMethod method
    ) internal view returns (uint256) {
        uint256 discount = _loyaltyDiscount(completedMilestones);
        uint256 methodAdjustment = method == PaymentMethod.Crypto
            ? CRYPTO_DISCOUNT_BPS
            : FIAT_SURCHARGE_BPS;

        uint256 totalDiscount = discount + methodAdjustment;
        if (totalDiscount >= 10000) return 0;

        return (baseAmount * (10000 - totalDiscount)) / 10000;
    }

    function _loyaltyDiscount(uint256 completed) internal view returns (uint256) {
        uint256 best = 0;
        for (uint256 i = 0; i < _tiers.length; i++) {
            if (completed >= _tiers[i].minCompleted && _tiers[i].discountBps > best) {
                best = _tiers[i].discountBps;
            }
        }
        return best;
    }

    function tierCount() external view returns (uint256) {
        return _tiers.length;
    }

    function getTier(uint256 index) external view returns (DiscountTier memory) {
        return _tiers[index];
    }
}
