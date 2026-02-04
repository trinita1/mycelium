// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { System } from "@latticexyz/world/src/System.sol";
import { Spore, Grid, SporeData, GridData } from "../codegen/index.sol";

contract EvolveSystem is System {
    uint256 public constant GRID_WIDTH = 20;
    uint256 public constant GRID_HEIGHT = 20;
    uint256 public constant EVOLUTION_INTERVAL = 1 hours;
    
    uint256 public lastEvolutionTime;
    
    event GlobalEvolution(uint256 blockNumber, uint256 timestamp);
    event SporeEvolved(uint256 indexed tokenId, uint256 newGeneration);
    event SporeBirth(uint256 indexed tokenId, uint256 x, uint256 y);
    event SporeDeath(uint256 indexed tokenId, uint256 x, uint256 y);
    
    error EvolutionTooEarly(uint256 timeRemaining);
    
    // Temporary grid for next state
    mapping(uint256 => mapping(uint256 => uint256)) public nextGrid;
    
    function evolve() external {
        uint256 timeSinceLast = block.timestamp - lastEvolutionTime;
        if (timeSinceLast < EVOLUTION_INTERVAL) {
            revert EvolutionTooEarly(EVOLUTION_INTERVAL - timeSinceLast);
        }
        
        lastEvolutionTime = block.timestamp;
        
        // Run Conway's Game of Life
        _runEvolutionCycle();
        
        emit GlobalEvolution(block.number, block.timestamp);
    }
    
    // Dev function for quick testing (remove in production)
    function evolveDev() external {
        _runEvolutionCycle();
        emit GlobalEvolution(block.number, block.timestamp);
    }
    
    function _runEvolutionCycle() internal {
        // Clear next grid
        for (uint256 x = 0; x < GRID_WIDTH; x++) {
            for (uint256 y = 0; y < GRID_HEIGHT; y++) {
                nextGrid[x][y] = 0;
            }
        }
        
        // Apply Conway's rules
        for (uint256 x = 0; x < GRID_WIDTH; x++) {
            for (uint256 y = 0; y < GRID_HEIGHT; y++) {
                uint256 neighbors = _countLiveNeighbors(x, y);
                uint256 currentSpore = Grid.getSporeId(x, y);
                bool isAlive = currentSpore != 0 && Spore.getIsAlive(currentSpore);
                
                if (isAlive) {
                    // Survival: 2 or 3 neighbors
                    if (neighbors == 2 || neighbors == 3) {
                        nextGrid[x][y] = currentSpore;
                        _incrementGeneration(currentSpore);
                    } else {
                        // Death: underpopulation or overpopulation
                        _handleDeath(currentSpore, x, y);
                    }
                } else {
                    // Birth: exactly 3 neighbors
                    if (neighbors == 3) {
                        uint256 newSpore = _createBirth(x, y);
                        nextGrid[x][y] = newSpore;
                    }
                }
            }
        }
        
        // Update grid state
        _updateGridState();
    }
    
    function _countLiveNeighbors(uint256 x, uint256 y) internal view returns (uint256) {
        uint256 count = 0;
        
        for (int256 dx = -1; dx <= 1; dx++) {
            for (int256 dy = -1; dy <= 1; dy++) {
                if (dx == 0 && dy == 0) continue;
                
                int256 nx = int256(x) + dx;
                int256 ny = int256(y) + dy;
                
                if (nx >= 0 && nx < int256(GRID_WIDTH) && ny >= 0 && ny < int256(GRID_HEIGHT)) {
                    uint256 sporeId = Grid.getSporeId(uint256(nx), uint256(ny));
                    if (sporeId != 0 && Spore.getIsAlive(sporeId)) {
                        count++;
                    }
                }
            }
        }
        
        return count;
    }
    
    function _incrementGeneration(uint256 tokenId) internal {
        SporeData memory spore = Spore.get(tokenId);
        spore.generation++;
        Spore.setGeneration(tokenId, spore.generation);
        emit SporeEvolved(tokenId, spore.generation);
    }
    
    function _handleDeath(uint256 tokenId, uint256 x, uint256 y) internal {
        Spore.setIsAlive(tokenId, false);
        Grid.deleteRecord(x, y);
        emit SporeDeath(tokenId, x, y);
    }
    
    function _createBirth(uint256 x, uint256 y) internal returns (uint256) {
        // Find average pattern of neighbors
        bytes32 parentHash = _calculateParentHash(x, y);
        
        uint256 tokenId = Spore.getOwner(0) == address(0) ? 1 : _getMaxTokenId() + 1;
        
        Spore.set(
            tokenId,
            SporeData({
                owner: address(0), // No owner for births - they become "wild"
                birthBlock: block.number,
                generation: 1,
                x: x,
                y: y,
                patternHash: keccak256(abi.encodePacked(parentHash, block.timestamp)),
                fusionCount: 0,
                isAlive: true
            })
        );
        
        emit SporeBirth(tokenId, x, y);
        return tokenId;
    }
    
    function _calculateParentHash(uint256 x, uint256 y) internal view returns (bytes32) {
        bytes32 combinedHash;
        uint256 count = 0;
        
        for (int256 dx = -1; dx <= 1; dx++) {
            for (int256 dy = -1; dy <= 1; dy++) {
                if (dx == 0 && dy == 0) continue;
                
                int256 nx = int256(x) + dx;
                int256 ny = int256(y) + dy;
                
                if (nx >= 0 && nx < int256(GRID_WIDTH) && ny >= 0 && ny < int256(GRID_HEIGHT)) {
                    uint256 sporeId = Grid.getSporeId(uint256(nx), uint256(ny));
                    if (sporeId != 0 && Spore.getIsAlive(sporeId)) {
                        combinedHash = keccak256(abi.encodePacked(
                            combinedHash,
                            Spore.getPatternHash(sporeId)
                        ));
                        count++;
                    }
                }
            }
        }
        
        return count > 0 ? combinedHash : keccak256(abi.encodePacked(block.timestamp));
    }
    
    function _getMaxTokenId() internal view returns (uint256) {
        // Simplified - in production, track this in storage
        return 0;
    }
    
    function _updateGridState() internal {
        for (uint256 x = 0; x < GRID_WIDTH; x++) {
            for (uint256 y = 0; y < GRID_HEIGHT; y++) {
                uint256 sporeId = nextGrid[x][y];
                if (sporeId != 0) {
                    Grid.set(x, y, GridData({
                        sporeId: sporeId,
                        lastUpdated: block.timestamp
                    }));
                } else {
                    Grid.deleteRecord(x, y);
                }
            }
        }
    }
    
    function getLastEvolutionTime() external view returns (uint256) {
        return lastEvolutionTime;
    }
    
    function canEvolve() external view returns (bool) {
        return block.timestamp >= lastEvolutionTime + EVOLUTION_INTERVAL;
    }
}
