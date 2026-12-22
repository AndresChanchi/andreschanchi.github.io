// SPDX-License-Identifier: MIT
pragma solidity ^0.9.0;

import "forge-std/Test.sol";
import {VersionRegistry} from "../../src/version-registry/boundary/VersionRegistry.sol";
import {NotOwner} from "../../src/version-registry/entity/VersionData.sol";

/// @title VersionRegistryFuzzTest
/// @notice Fuzz tests for VersionRegistry.
contract VersionRegistryFuzzTest is Test {
    VersionRegistry internal registry;

    function setUp() public {
        registry = new VersionRegistry();
    }

    function testFuzz_Publish_SetsActive(
        string calldata manifestId,
        bytes32 descriptorHash
    ) public {
        vm.assume(bytes(manifestId).length > 0);
        vm.assume(descriptorHash != bytes32(0));
        registry.publishVersion(manifestId, descriptorHash);
        assertEq(registry.getActiveVersion(), manifestId);
    }

    function testFuzz_PublishMultiple_ActiveIsLast(
        uint8 count,
        string calldata lastId
    ) public {
        count = uint8(bound(count, 1, 50));
        vm.assume(bytes(lastId).length > 0);
        for (uint8 i = 0; i < count; i++) {
            registry.publishVersion(
                vm.toString(uint256(i)),
                bytes32(uint256(i) + 1)
            );
        }
        registry.publishVersion(lastId, bytes32(uint256(1)));
        assertEq(registry.getActiveVersion(), lastId);
    }

    function testFuzz_RollbackToAnyIndex(uint8 count, uint8 rollbackIndex) public {
        count = uint8(bound(count, 1, 30));
        for (uint8 i = 0; i < count; i++) {
            registry.publishVersion(
                vm.toString(uint256(i)),
                bytes32(uint256(i) + 1)
            );
        }
        rollbackIndex = uint8(bound(rollbackIndex, 0, count - 1));
        registry.rollbackTo(rollbackIndex);
        assertEq(registry.getActiveVersion(), vm.toString(uint256(rollbackIndex)));
    }

    function testFuzz_TwoStepOwnership(address newOwner) public {
        vm.assume(newOwner != address(0));
        registry.transferOwnership(newOwner);
        assertEq(registry.pendingOwner(), newOwner);
        assertEq(registry.owner(), address(this), "owner unchanged until accept");
        vm.prank(newOwner);
        registry.acceptOwnership();
        assertEq(registry.owner(), newOwner);
        assertEq(registry.pendingOwner(), address(0));
    }

    function testFuzz_Publish_RevertsIfNotOwner(
        address caller,
        string calldata manifestId
    ) public {
        vm.assume(caller != address(this));
        vm.prank(caller);
        vm.expectRevert(NotOwner.selector);
        registry.publishVersion(manifestId, bytes32(uint256(1)));
    }
}
