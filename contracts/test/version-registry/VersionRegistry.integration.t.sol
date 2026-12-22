// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {VersionRegistry} from "../../src/version-registry/boundary/VersionRegistry.sol";
import {NotOwner, IndexOutOfBounds} from "../../src/version-registry/entity/VersionData.sol";

/// @title VersionRegistryIntegrationTest
/// @notice Full lifecycle flows across multiple functions.
contract VersionRegistryIntegrationTest is Test {
    VersionRegistry internal registry;
    address internal user;

    function setUp() public {
        user = makeAddr("user");
        registry = new VersionRegistry();
    }

    function test_FullLifecycle_PublishRollbackPublish() public {
        // 1. Publish v1
        bytes32 h1 = keccak256("manifest-v1");
        registry.publishVersion("irys-v1", h1);
        assertEq(registry.getActiveVersion(), "irys-v1");

        // 2. Publish v2
        bytes32 h2 = keccak256("manifest-v2");
        registry.publishVersion("irys-v2", h2);
        assertEq(registry.getActiveVersion(), "irys-v2");

        // 3. Verify history
        assertEq(registry.getVersion(0), "irys-v1");
        assertEq(registry.getVersion(1), "irys-v2");

        // 4. Rollback to v1
        registry.rollbackTo(0);
        assertEq(registry.getActiveVersion(), "irys-v1");

        // 5. Verify v2 still in history
        assertEq(registry.getVersion(1), "irys-v2");

        // 6. Publish v3 after rollback (index 2)
        bytes32 h3 = keccak256("manifest-v3");
        registry.publishVersion("irys-v3", h3);
        assertEq(registry.getActiveVersion(), "irys-v3");

        // 7. All history preserved
        assertEq(registry.getVersion(0), "irys-v1");
        assertEq(registry.getVersion(1), "irys-v2");
        assertEq(registry.getVersion(2), "irys-v3");
    }

    function test_AccessControl_TransferOwnershipFlow() public {
        // User cannot publish
        vm.prank(user);
        vm.expectRevert(NotOwner.selector);
        registry.publishVersion("blocked", keccak256("x"));

        // Owner publishes
        registry.publishVersion("allowed", keccak256("y"));
        assertEq(registry.getActiveVersion(), "allowed");

        // Owner transfers ownership
        registry.transferOwnership(user);
        assertEq(registry.owner(), user);

        // Old owner cannot publish
        vm.expectRevert(NotOwner.selector);
        registry.publishVersion("blocked2", keccak256("z"));

        // New owner can publish
        vm.prank(user);
        registry.publishVersion("new-owner", keccak256("w"));
        assertEq(registry.getActiveVersion(), "new-owner");
    }

    function test_Revert_RollbackOutOfBounds() public {
        registry.publishVersion("only-one", keccak256("x"));
        vm.expectRevert(IndexOutOfBounds.selector);
        registry.rollbackTo(1);
    }

    function test_Revert_PublishRevertsIfNotOwner() public {
        vm.prank(user);
        vm.expectRevert(NotOwner.selector);
        registry.publishVersion("nope", keccak256("n"));
    }

    function test_Revert_RollbackRevertsIfNotOwner() public {
        registry.publishVersion("v1", keccak256("v1"));
        vm.prank(user);
        vm.expectRevert(NotOwner.selector);
        registry.rollbackTo(0);
    }
}
