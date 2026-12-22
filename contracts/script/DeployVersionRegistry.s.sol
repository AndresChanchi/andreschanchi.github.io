// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Script.sol";
import "forge-std/console2.sol";
import {VersionRegistry} from "../src/version-registry/boundary/VersionRegistry.sol";

/// @title DeployVersionRegistry
/// @notice Deploys VersionRegistry to the target chain (IrysVM).
/// @dev Requires PRIVATE_KEY env var.
/// Usage (dry run):
///   forge script script/DeployVersionRegistry.s.sol --rpc-url $IRYS_RPC_URL
/// Usage (broadcast):
///   forge script script/DeployVersionRegistry.s.sol --rpc-url $IRYS_RPC_URL --broadcast
contract DeployVersionRegistry is Script {
    function run() external returns (VersionRegistry registry) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);
        registry = new VersionRegistry();
        vm.stopBroadcast();

        console2.log("VersionRegistry deployed at:", address(registry));
        console2.log("Owner:", registry.owner());
    }
}
