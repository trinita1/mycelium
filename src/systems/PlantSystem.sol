// SPDX-License-Identifier: MIT
pragma solidity >=0.8.21;

import { System } from "@latticexyz/world/src/System.sol";
import { Spore, Grid, Config, SporeData, GridData } from "../codegen/index.sol";
import { addressToEntityKey } from "../addressToEntityKey.sol";

contract PlantSystem is System {
    uint256 public totalSpores;
    
    uint256 public constant GRID_WIDTH = 20;
    uint256 public constant GRID_HEIGHT = 20;
    uint256 public constant MINT_FEE = 0.0001 ether;
    
    event SporePlanted(
        uint256 indexed tokenId,
        address indexed owner,
        uint256 x,
        uint256 y
    );
    
    error PositionOccupied(uint256 x, uint256 y);
    error OutOfBounds(uint256 x, uint256 y);
    error InsufficientFee(uint256 sent, uint256 required);
    
    function plant(uint256 x, uint256 y) external payable returns (uint256) {
        if (x >= GRID_WIDTH || y >= GRID_HEIGHT) {
            revert OutOfBounds(x, y);
        }
        
        if (msg.value < MINT_FEE) {
            revert InsufficientFee(msg.value, MINT_FEE);
        }
        
        uint256 existingSpore = Grid.getSporeId(x, y);
        if (existingSpore != 0) {
            revert PositionOccupied(x, y);
        }
        
        uint256 tokenId = ++totalSpores;
        
        bytes32 patternHash = keccak256(abi.encodePacked(
            tokenId,
            block.timestamp,
            msg.sender
        ));
        
        Spore.set(
            tokenId,
            SporeData({
                owner: msg.sender,
                birthBlock: block.number,
                generation: 1,
                x: x,
                y: y,
                patternHash: patternHash,
                fusionCount: 0,
                isAlive: true
            })
        );
        
        Grid.set(
            x,
            y,
            GridData({
                sporeId: tokenId,
                lastUpdated: block.timestamp
            })
        );
        
        // Fee distribution (simplified for testnet)
        // 2% to creator, 1% to evolution, 97% to treasury
        // In testnet version, just keep in contract for now
        
        emit SporePlanted(tokenId, msg.sender, x, y);
        
        return tokenId;
    }
    
    function getSpore(uint256 tokenId) external view returns (SporeData memory) {
        return Spore.get(tokenId);
    }
    
    function getGridCell(uint256 x, uint256 y) external view returns (GridData memory) {
        return Grid.get(x, y);
    }
}
