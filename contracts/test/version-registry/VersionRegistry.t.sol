// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {VersionRegistry} from "../../src/version-registry/boundary/VersionRegistry.sol";
import {NotOwner, IndexOutOfBounds} from "../../src/version-registry/entity/VersionData.sol";

contract VersionRegistryTest is Test {
    VersionRegistry internal registry;
    address internal owner = address(this);
    address internal other = address(0xBEEF);

    function setUp() public {
        registry = new VersionRegistry();
    }

    function test_PublishVersion_SetsActive() public {
        bytes32 hash = keccak256("descriptor-v1");
        registry.publishVersion("irys-tx-id-1", hash);
        assertEq(registry.getActiveVersion(), "irys-tx-id-1");
    }

    function test_Rollback_PreservesHistory() public {
        bytes32 h1 = keccak256("v1");
        bytes32 h2 = keccak256("v2");
        registry.publishVersion("v1", h1);
        registry.publishVersion("v2", h2);
        registry.rollbackTo(0);
        assertEq(registry.getActiveVersion(), "v1");
        assertEq(registry.getVersion(1), "v2");
    }

    function test_Publish_RevertsIfNotOwner() public {
        vm.prank(other);
        vm.expectRevert(NotOwner.selector);
        registry.publishVersion("hack", keccak256("x"));
    }

    function test_TransferOwnership() public {
        registry.transferOwnership(other);
        assertEq(registry.owner(), other);
    }
}
