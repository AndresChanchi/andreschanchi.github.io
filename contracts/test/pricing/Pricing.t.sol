// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {Pricing} from "../../src/pricing/boundary/Pricing.sol";
import {PaymentMethod} from "../../src/pricing/entity/PricingData.sol";

contract PricingTest is Test {
    Pricing internal pricing;

    function setUp() public {
        pricing = new Pricing();
    }

    function test_NoDiscount() public {
        uint256 amount = pricing.calculateAmount(1 ether, 0, PaymentMethod.Crypto);
        // 1 ether * (10000 - 500) / 10000 = 0.95 ether
        assertEq(amount, 0.95 ether);
    }

    function test_LoyaltyTier1() public {
        uint256 amount = pricing.calculateAmount(1 ether, 1, PaymentMethod.Crypto);
        // 2% + 5% = 7% discount -> 0.93 ether
        assertEq(amount, 0.93 ether);
    }

    function test_LoyaltyTier5() public {
        uint256 amount = pricing.calculateAmount(1 ether, 5, PaymentMethod.Crypto);
        // 5% + 5% = 10% -> 0.90 ether
        assertEq(amount, 0.90 ether);
    }

    function test_FiatSurcharge() public {
        uint256 amount = pricing.calculateAmount(1 ether, 0, PaymentMethod.Fiat);
        // -10% surcharge -> 1.10 ether
        assertEq(amount, 1.10 ether);
    }

    function test_LoyaltyAndFiat() public {
        uint256 cryptoAmount = pricing.calculateAmount(1 ether, 5, PaymentMethod.Crypto);
        uint256 fiatAmount = pricing.calculateAmount(1 ether, 5, PaymentMethod.Fiat);
        // Fiat should be more expensive than crypto
        assertGt(fiatAmount, cryptoAmount);
    }
}
