// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { System } from "@latticexyz/world/src/System.sol";
import { Spore, Grid, SporeData, GridData } from "../codegen/index.sol";

contract FusionSystem is System {
    uint256 public constant FUSION_DISTANCE = 2;
    uint256 public constant GRID_WIDTH = 20;
    uint256 public constant GRID_HEIGHT = 20;
    
    event Fusion(
        uint256 indexed spore1,
        uint256 indexed spore2,
        uint256 indexed newSpore,
        address owner
    );
    
    error NotSporeOwner(uint256 tokenId);
    error SameSpore();
    error SporesTooFar(uint256 distance);
    error SporeNotAlive(uint256 tokenId);
    error PositionOccupied(uint256 x, uint256 y);
    
    function fuse(uint256 spore1, uint256 spore2) external returns (uint256) {
        // Ownership check
        if (Spore.getOwner(spore1) != msg.sender) {
            revert NotSporeOwner(spore1);
        }
        if (Spore.getOwner(spore2) != msg.sender) {
            revert NotSporeOwner(spore2);
        }
        
        if (spore1 == spore2) {
            revert SameSpore();
        }
        
        // Both must be alive
        if (!Spore.getIsAlive(spore1)) {
            revert SporeNotAlive(spore1);
        }
        if (!Spore.getIsAlive(spore2)) {
            revert SporeNotAlive(spore2);
        }
        
        SporeData memory data1 = Spore.get(spore1);
        SporeData memory data2 = Spore.get(spore2);
        
        // Check distance
        uint256 distance = _calculateDistance(data1.x, data1.y, data2.x, data2.y);
        if (distance > FUSION_DISTANCE) {
            revert SporesTooFar(distance);
        }
        
        // Calculate new position (midpoint)
        uint256 newX = (data1.x + data2.x) / 2;
        uint256 newY = (data1.y + data2.y) / 2;
        
        // Check if position is free
        uint256 existing = Grid.getSporeId(newX, newY);
        if (existing != 0 && existing != spore1 && existing != spore2) {
            revert PositionOccupied(newX, newY);
        }
        
        // Create fusion
        uint256 newSpore = _createFusion(spore1, spore2, data1, data2, newX, newY);
        
        // Clean up old spores
        _cleanupSpore(spore1, data1.x, data1.y);
        _cleanupSpore(spore2, data2.x, data2.y);
        
        emit Fusion(spore1, spore2, newSpore, msg.sender);
        
        return newSpore;
    }
    
    function _createFusion(
        uint256 s1,
        uint256 s2,
        SporeData memory d1,
        SporeData memory d2,
        uint256 newX,
        uint256 newY
    ) internal returns (uint256) {
        // Generate new token ID
        uint256 newId = uint256(keccak256(abi.encodePacked(s1, s2, block.timestamp)));
        
        // Combine pattern hashes
        bytes32 newPattern = keccak256(abi.encodePacked(
            d1.patternHash,
            d2.patternHash,
            block.timestamp,
            block.prevrandao
        ));
        
        // Higher generation from parents + 1
        uint256 newGeneration = d1.generation > d2.generation ? d1.generation : d2.generation;
        newGeneration++;
        
        Spore.set(
            newId,
            SporeData({
                owner: msg.sender,
                birthBlock: block.number,
                generation: newGeneration,
                x: newX,
                y: newY,
                patternHash: newPattern,
                fusionCount: d1.fusionCount + d2.fusionCount + 1,
                isAlive: true
            })
        );
        
        Grid.set(newX, newY, GridData({
            sporeId: newId,
            lastUpdated: block.timestamp
        }));
        
        return newId;
    }
    
    function _cleanupSpore(uint256 tokenId, uint256 x, uint256 y) internal {
        Spore.deleteRecord(tokenId);
        Grid.deleteRecord(x, y);
    }
    
    function _calculateDistance(
        uint256 x1,
        uint256 y1,
        uint256 x2,
        uint256 y2
    ) internal pure returns (uint256) {
        // Manhattan distance
        uint256 dx = x1 > x2 ? x1 - x2 : x2 - x1;
        uint256 dy = y1 > y2 ? y1 - y2 : y2 - y1;
        return dx + dy;
    }
    
    function canFuse(uint256 spore1, uint256 spore2) external view returns (bool, string memory) {
        if (Spore.getOwner(spore1) != msg.sender) return (false, "Not owner of spore 1");
        if (Spore.getOwner(spore2) != msg.sender) return (false, "Not owner of spore 2");
        if (!Spore.getIsAlive(spore1)) return (false, "Spore 1 not alive");
        if (!Spore.getIsAlive(spore2)) return (false, "Spore 2 not alive");
        
        SporeData memory d1 = Spore.get(spore1);
        SporeData memory d2 = Spore.get(spore2);
        
        uint256 dist = _calculateDistance(d1.x, d1.y, d2.x, d2.y);
        if (dist > FUSION_DISTANCE) return (false, "Too far");
        
        return (true, "Can fuse");
    }
}
