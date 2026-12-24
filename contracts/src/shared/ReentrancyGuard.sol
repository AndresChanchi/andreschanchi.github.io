// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

/// @title ReentrancyGuard
/// @notice Minimal reentrancy guard (nonReentrant modifier).
/// @dev Uses a single storage slot. Suitable for contracts with external calls.
abstract contract ReentrancyGuard {
    uint256 private _locked = 1;

    error Reentrancy();

    modifier nonReentrant() {
        if (_locked != 1) revert Reentrancy();
        _locked = 2;
        _;
        _locked = 1;
    }
}
