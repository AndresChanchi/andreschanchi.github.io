// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {VersionRegistry} from "../../src/version-registry/boundary/VersionRegistry.sol";

/// @title VersionRegistryForkTest
/// @notice Fork tests against IrysVM mainnet.
/// @dev Requires IRYS_RPC_URL env var. Skips gracefully if not set or unreachable.
/// Run explicitly:
///   IRYS_RPC_URL=https://... forge test --match-contract VersionRegistryForkTest -vv
contract VersionRegistryForkTest is Test {
    uint256 internal constant IRYS_MAINNET_CHAIN_ID = 3282;

    function _forkOrSkip() internal returns (bool) {
        string memory rpc = vm.envOr("IRYS_RPC_URL", string(""));
        if (bytes(rpc).length == 0) {
            vm.skip(true);
            return false;
        }
        try vm.createSelectFork(rpc) {
            return true;
        } catch {
            vm.skip(true);
            return false;
        }
    }

    function test_Fork_ChainId() public {
        if (!_forkOrSkip()) return;
        assertEq(block.chainid, IRYS_MAINNET_CHAIN_ID, "not on IrysVM");
    }

    function test_Fork_DeployAndPublish() public {
        if (!_forkOrSkip()) return;
        VersionRegistry registry = new VersionRegistry();
        registry.publishVersion("fork-manifest-1", keccak256("fork-1"));
        assertEq(registry.getActiveVersion(), "fork-manifest-1");
    }

    function test_Fork_DeployGasCost() public {
        if (!_forkOrSkip()) return;
        uint256 gasBefore = gasleft();
        new VersionRegistry();
        uint256 gasUsed = gasBefore - gasleft();
        emit log_named_uint("VersionRegistry deploy gas on IrysVM", gasUsed);
    }
}
