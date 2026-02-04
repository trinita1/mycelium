// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { Test, console } from "forge-std/Test.sol";
import { PlantSystem } from "../src/systems/PlantSystem.sol";
import { EvolveSystem } from "../src/systems/EvolveSystem.sol";
import { FusionSystem } from "../src/systems/FusionSystem.sol";

contract MyceliumTest is Test {
    PlantSystem public plantSystem;
    EvolveSystem public evolveSystem;
    FusionSystem public fusionSystem;
    
    address public owner = address(1);
    address public player = address(2);
    
    function setUp() public {
        vm.startPrank(owner);
        
        // Deploy systems
        plantSystem = new PlantSystem();
        evolveSystem = new EvolveSystem();
        fusionSystem = new FusionSystem();
        
        vm.stopPrank();
    }
    
    function test_PlantSpore() public {
        vm.startPrank(player);
        
        uint256 tokenId = plantSystem.plant{value: 0.0001 ether}(5, 5);
        
        assertEq(tokenId, 1, "First spore should have ID 1");
        
        vm.stopPrank();
    }
    
    function test_PlantSporeInsufficientFee() public {
        vm.startPrank(player);
        
        vm.expectRevert();
        plantSystem.plant{value: 0.00001 ether}(5, 5);
        
        vm.stopPrank();
    }
    
    function test_PlantSporeOutOfBounds() public {
        vm.startPrank(player);
        
        vm.expectRevert();
        plantSystem.plant{value: 0.0001 ether}(25, 5);
        
        vm.stopPrank();
    }
    
    function test_PlantMultipleSpores() public {
        vm.startPrank(player);
        
        uint256 token1 = plantSystem.plant{value: 0.0001 ether}(5, 5);
        uint256 token2 = plantSystem.plant{value: 0.0001 ether}(6, 6);
        
        assertEq(token1, 1);
        assertEq(token2, 2);
        
        vm.stopPrank();
    }
    
    function test_EvolutionTooEarly() public {
        vm.startPrank(player);
        
        // Plant initial spores
        plantSystem.plant{value: 0.0001 ether}(5, 5);
        plantSystem.plant{value: 0.0001 ether}(5, 6);
        plantSystem.plant{value: 0.0001 ether}(5, 7);
        
        vm.stopPrank();
        
        // Try to evolve immediately (should fail)
        vm.expectRevert();
        evolveSystem.evolve();
    }
    
    function test_EvolutionWithTimeWarp() public {
        vm.startPrank(player);
        
        // Plant a line of 3 spores (classic blinker pattern)
        plantSystem.plant{value: 0.0001 ether}(5, 5);
        plantSystem.plant{value: 0.0001 ether}(5, 6);
        plantSystem.plant{value: 0.0001 ether}(5, 7);
        
        vm.stopPrank();
        
        // Warp time forward
        vm.warp(block.timestamp + 2 hours);
        
        // Now evolution should work
        evolveSystem.evolve();
        
        // Check that evolution happened
        assertEq(evolveSystem.lastEvolutionTime(), block.timestamp);
    }
    
    function test_EvolutionDevBypass() public {
        vm.startPrank(owner);
        
        // Plant spores
        plantSystem.plant{value: 0.0001 ether}(5, 5);
        plantSystem.plant{value: 0.0001 ether}(5, 6);
        plantSystem.plant{value: 0.0001 ether}(5, 7);
        
        // Use dev function (no time check)
        evolveSystem.evolveDev();
        
        vm.stopPrank();
    }
    
    function test_CanEvolveCheck() public {
        assertFalse(evolveSystem.canEvolve(), "Should not be able to evolve immediately");
        
        vm.warp(block.timestamp + 2 hours);
        
        assertTrue(evolveSystem.canEvolve(), "Should be able to evolve after 2 hours");
    }
    
    function test_Fusion() public {
        vm.startPrank(player);
        
        // Plant two nearby spores
        uint256 s1 = plantSystem.plant{value: 0.0001 ether}(5, 5);
        uint256 s2 = plantSystem.plant{value: 0.0001 ether}(6, 6);
        
        // Fuse them
        uint256 fused = fusionSystem.fuse(s1, s2);
        
        assertGt(fused, 0, "Fused spore should have valid ID");
        
        vm.stopPrank();
    }
    
    function test_FusionTooFar() public {
        vm.startPrank(player);
        
        // Plant two distant spores
        uint256 s1 = plantSystem.plant{value: 0.0001 ether}(5, 5);
        uint256 s2 = plantSystem.plant{value: 0.0001 ether}(15, 15);
        
        // Should revert (distance > 2)
        vm.expectRevert();
        fusionSystem.fuse(s1, s2);
        
        vm.stopPrank();
    }
    
    function test_FusionNotOwner() public {
        vm.startPrank(player);
        uint256 s1 = plantSystem.plant{value: 0.0001 ether}(5, 5);
        vm.stopPrank();
        
        vm.startPrank(address(3));
        uint256 s2 = plantSystem.plant{value: 0.0001 ether}(6, 6);
        
        // Player 2 tries to fuse player 1's spore
        vm.expectRevert();
        fusionSystem.fuse(s1, s2);
        
        vm.stopPrank();
    }
    
    function test_CanFuseCheck() public {
        vm.startPrank(player);
        
        uint256 s1 = plantSystem.plant{value: 0.0001 ether}(5, 5);
        uint256 s2 = plantSystem.plant{value: 0.0001 ether}(6, 6);
        
        (bool canFuse, string memory reason) = fusionSystem.canFuse(s1, s2);
        assertTrue(canFuse, reason);
        
        vm.stopPrank();
    }
    
    function test_ConwayRulesCountNeighbors() public {
        vm.startPrank(player);
        
        // Create a block of 4 spores (center should have 3 neighbors)
        plantSystem.plant{value: 0.0001 ether}(5, 5);
        plantSystem.plant{value: 0.0001 ether}(5, 6);
        plantSystem.plant{value: 0.0001 ether}(6, 5);
        plantSystem.plant{value: 0.0001 ether}(6, 6);
        
        vm.stopPrank();
        
        // Test via evolveDev to see state changes
        vm.startPrank(owner);
        evolveSystem.evolveDev();
        vm.stopPrank();
    }
}
