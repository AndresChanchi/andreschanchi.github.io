// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {VersionRegistry} from "../../src/version-registry/boundary/VersionRegistry.sol";
import {
    NotOwner,
    IndexOutOfBounds,
    NotPendingOwner,
    NoPendingOwner,
    EmptyManifestId,
    ZeroDescriptorHash,
    TooManyVersions
} from "../../src/version-registry/entity/VersionData.sol";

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

    function test_TwoStepOwnership_TransferDoesNotChangeOwner() public {
        registry.transferOwnership(other);
        assertEq(registry.owner(), owner, "owner should not change yet");
        assertEq(registry.pendingOwner(), other, "pendingOwner should be set");
    }

    function test_TwoStepOwnership_AcceptChangesOwner() public {
        registry.transferOwnership(other);
        vm.prank(other);
        registry.acceptOwnership();
        assertEq(registry.owner(), other, "owner should change after accept");
        assertEq(registry.pendingOwner(), address(0), "pendingOwner cleared");
    }

    function test_TwoStepOwnership_RevertIfNotPending() public {
        registry.transferOwnership(other);
        vm.prank(address(0xCAFE));
        vm.expectRevert(NotPendingOwner.selector);
        registry.acceptOwnership();
    }

    function test_TwoStepOwnership_RevertIfNoPending() public {
        vm.expectRevert(NoPendingOwner.selector);
        registry.acceptOwnership();
    }

    function test_Publish_RevertsOnEmptyManifest() public {
        vm.expectRevert(EmptyManifestId.selector);
        registry.publishVersion("", keccak256("x"));
    }

    function test_Publish_RevertsOnZeroHash() public {
        vm.expectRevert(ZeroDescriptorHash.selector);
        registry.publishVersion("valid-id", bytes32(0));
    }

    function test_Publish_MaxVersionsConstant() public view {
        assertEq(registry.MAX_VERSIONS(), 1000);
    }
}
