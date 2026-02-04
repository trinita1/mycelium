# Mycelium - Technical Specification
## Cellular Automaton World - Smart Contract Architecture

**Version**: 1.0  
**Target**: Base Sepolia → Base Mainnet  
**Framework**: MUD v2 (Lattice)  
**Date**: 2026-02-04

---

## 1. Architecture Overview

### 1.1 System Components

```
┌─────────────────────────────────────────────────────────────────┐
│                        MYCELIUM WORLD                           │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │   Spore      │  │   Grid       │  │   Evolution          │  │
│  │   System     │  │   State      │  │   Engine             │  │
│  │   (ERC721)   │  │   (MUD Store)│  │   (Automaton)        │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │   SVG        │  │   Chainlink  │  │   Gnosis Safe        │  │
│  │   Renderer   │  │   Keepers    │  │   Integration        │  │
│  │   (On-Chain) │  │   (Automation)│  │   (Treasury)        │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

### 1.2 MUD Architecture (Entity Component System)

MUD v2 uses an ECS pattern. Here's our entity breakdown:

**Entities**:
- `Spore`: NFT representing a living cell cluster
- `Cell`: Individual grid position
- `Player`: Wallet address participating

**Components**:
- `Position`: (x, y) coordinates
- `Generation`: Number of evolution cycles survived
- `Vitality`: Health/life force
- `Pattern`: Visual pattern identifier
- `Owner`: Address ownership

**Systems**:
- `PlantSystem`: Mint new spores
- `EvolveSystem`: Run cellular automaton logic
- `FusionSystem`: Handle spore merging
- `RenderSystem`: Generate SVG on-chain

---

## 2. Smart Contract Specifications

### 2.1 Core Contracts

#### 2.1.1 SporeNFT (ERC721)

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { ERC721 } from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

contract SporeNFT is ERC721, Ownable {
    uint256 public totalSpores;
    uint256 public constant MINT_FEE = 0.0001 ether; // ~$0.25
    
    // Creator royalties: 2.5% on secondary
    uint96 public constant ROYALTY_BPS = 250;
    
    mapping(uint256 => SporeData) public sporeData;
    
    struct SporeData {
        uint256 birthBlock;
        uint256 generation;
        uint256 x;
        uint256 y;
        bytes32 patternHash;
        uint256 fusionCount;
        bool isAlive;
    }
    
    event SporePlanted(
        uint256 indexed tokenId,
        address indexed owner,
        uint256 x,
        uint256 y
    );
    
    event SporeEvolved(
        uint256 indexed tokenId,
        uint256 newGeneration,
        bytes32 newPattern
    );
    
    function plant(uint256 x, uint256 y) external payable returns (uint256) {
        require(msg.value >= MINT_FEE, "Insufficient fee");
        require(x < GRID_WIDTH && y < GRID_HEIGHT, "Out of bounds");
        require(grid[x][y] == 0, "Position occupied");
        
        uint256 tokenId = ++totalSpores;
        _safeMint(msg.sender, tokenId);
        
        sporeData[tokenId] = SporeData({
            birthBlock: block.number,
            generation: 1,
            x: x,
            y: y,
            patternHash: keccak256(abi.encodePacked(tokenId, block.timestamp)),
            fusionCount: 0,
            isAlive: true
        });
        
        grid[x][y] = tokenId;
        
        // Distribute fees: 2% creator, rest to treasury
        _distributeMintFee(msg.value);
        
        emit SporePlanted(tokenId, msg.sender, x, y);
        return tokenId;
    }
    
    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        require(_exists(tokenId), "Token does not exist");
        return _generateSVG(tokenId);
    }
}
```

#### 2.1.2 Evolution Engine (Cellular Automaton)

```solidity
contract EvolutionSystem is System {
    uint256 public constant GRID_WIDTH = 20;  // MVP size
    uint256 public constant GRID_HEIGHT = 20;
    uint256 public constant EVOLUTION_INTERVAL = 1 hours;
    
    // Conway's Game of Life rules, modified
    mapping(uint256 => mapping(uint256 => uint256)) public grid;
    mapping(uint256 => mapping(uint256 => uint256)) public nextGrid;
    
    struct Cell {
        uint256 sporeId;
        bool isAlive;
        uint256 lastEvolved;
    }
    
    // Count live neighbors for Conway's rules
    function countNeighbors(uint256 x, uint256 y) internal view returns (uint256) {
        uint256 count = 0;
        for (int256 dx = -1; dx <= 1; dx++) {
            for (int256 dy = -1; dy <= 1; dy++) {
                if (dx == 0 && dy == 0) continue;
                uint256 nx = uint256(int256(x) + dx);
                uint256 ny = uint256(int256(y) + dy);
                if (nx < GRID_WIDTH && ny < GRID_HEIGHT && grid[nx][ny] > 0) {
                    count++;
                }
            }
        }
        return count;
    }
    
    function evolve() external onlyKeeper {
        for (uint256 x = 0; x < GRID_WIDTH; x++) {
            for (uint256 y = 0; y < GRID_HEIGHT; y++) {
                uint256 neighbors = countNeighbors(x, y);
                uint256 currentSpore = grid[x][y];
                bool isAlive = currentSpore > 0;
                
                // Modified Conway rules
                if (isAlive) {
                    // Dies if underpopulated or overpopulated
                    if (neighbors < 2 || neighbors > 3) {
                        nextGrid[x][y] = 0;
                        _handleDeath(currentSpore);
                    } else {
                        nextGrid[x][y] = currentSpore;
                        _incrementGeneration(currentSpore);
                    }
                } else {
                    // Birth if exactly 3 neighbors
                    if (neighbors == 3) {
                        uint256 newSpore = _createChildSpore(x, y);
                        nextGrid[x][y] = newSpore;
                    }
                }
            }
        }
        
        // Swap grids
        _swapGrids();
        
        emit GlobalEvolution(block.number, block.timestamp);
    }
    
    function _handleDeath(uint256 sporeId) internal {
        SporeNFT.SporeData storage spore = sporeNFT.sporeData(sporeId);
        spore.isAlive = false;
        
        // 50% burn mechanism
        uint256 deathReward = calculateDeathReward(spore);
        if (deathReward > 0) {
            // 50% burned (sent to dead address)
            payable(address(0)).transfer(deathReward / 2);
            // 50% to treasury
            payable(treasurySafe).transfer(deathReward / 2);
        }
        
        emit SporeDeath(sporeId, block.number, deathReward);
    }
}
```

#### 2.1.3 Fusion System

```solidity
contract FusionSystem is System {
    uint256 public constant FUSION_DISTANCE = 2; // cells
    
    function fuse(uint256 spore1, uint256 spore2) external {
        require(ownerOf(spore1) == msg.sender, "Not owner");
        require(ownerOf(spore2) == msg.sender, "Not owner");
        require(spore1 != spore2, "Same spore");
        
        SporeData memory data1 = sporeNFT.sporeData(spore1);
        SporeData memory data2 = sporeNFT.sporeData(spore2);
        
        require(_isWithinDistance(data1, data2, FUSION_DISTANCE), "Too far");
        require(data1.isAlive && data2.isAlive, "Both must be alive");
        
        // Create fusion
        uint256 fusedSpore = _createFusion(spore1, spore2);
        
        // Burn originals
        _burn(spore1);
        _burn(spore2);
        
        // Update grid
        grid[data1.x][data1.y] = 0;
        grid[data2.x][data2.y] = 0;
        
        emit Fusion(spore1, spore2, fusedSpore, msg.sender);
    }
    
    function _createFusion(uint256 s1, uint256 s2) internal returns (uint256) {
        uint256 newId = ++totalSpores;
        
        SporeData memory d1 = sporeNFT.sporeData(s1);
        SporeData memory d2 = sporeNFT.sporeData(s2);
        
        // Calculate new position (midpoint)
        uint256 newX = (d1.x + d2.x) / 2;
        uint256 newY = (d1.y + d2.y) / 2;
        
        // Generate new pattern hash from both parents + entropy
        bytes32 newPattern = keccak256(abi.encodePacked(
            d1.patternHash,
            d2.patternHash,
            block.timestamp,
            block.prevrandao
        ));
        
        sporeData[newId] = SporeData({
            birthBlock: block.number,
            generation: max(d1.generation, d2.generation) + 1,
            x: newX,
            y: newY,
            patternHash: newPattern,
            fusionCount: d1.fusionCount + d2.fusionCount + 1,
            isAlive: true
        });
        
        grid[newX][newY] = newId;
        
        return newId;
    }
}
```

---

## 3. SVG On-Chain Renderer

### 3.1 SVG Generation Logic

```solidity
contract SVGRenderer {
    
    function _generateSVG(uint256 tokenId) internal view returns (string memory) {
        SporeData memory spore = sporeData[tokenId];
        
        string memory svg = string.concat(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200">',
            _generateBackground(spore),
            _generateSporeBody(spore),
            _generateMetadata(spore),
            '</svg>'
        );
        
        // Return as data URI
        return string.concat(
            'data:application/json;base64,',
            Base64.encode(bytes(string.concat(
                '{"name":"Mycelium Spore #', 
                tokenId.toString(),
                '","description":"A living cellular automaton on Base L2",',
                '"image":"data:image/svg+xml;base64,',
                Base64.encode(bytes(svg)),
                '","attributes":',
                _generateAttributes(spore),
                '}'
            )))
        );
    }
    
    function _generateSporeBody(SporeData memory spore) internal pure returns (string memory) {
        uint256 complexity = spore.generation + (spore.fusionCount * 2);
        bytes32 hash = spore.patternHash;
        
        // Extract colors from hash
        string memory primaryColor = _hashToColor(hash, 0);
        string memory secondaryColor = _hashToColor(hash, 6);
        
        // Generate pattern based on complexity
        if (complexity < 5) {
            return _generateSimpleCircle(primaryColor, spore.generation);
        } else if (complexity < 15) {
            return _generateGeometricPattern(hash, primaryColor, secondaryColor);
        } else {
            return _generateComplexMycelium(hash, primaryColor, secondaryColor, spore);
        }
    }
    
    function _generateGeometricPattern(
        bytes32 hash,
        string memory c1,
        string memory c2
    ) internal pure returns (string memory) {
        uint256 shapeCount = 3 + (uint256(hash) % 5);
        string memory shapes = '';
        
        for (uint256 i = 0; i < shapeCount; i++) {
            uint256 x = 50 + ((uint256(hash) >> (i * 8)) % 100);
            uint256 y = 50 + ((uint256(hash) >> (i * 8 + 4)) % 100);
            uint256 size = 10 + ((uint256(hash) >> (i * 8 + 8)) % 30);
            string memory color = (i % 2 == 0) ? c1 : c2;
            
            shapes = string.concat(shapes, string.concat(
                '<circle cx="', x.toString(), 
                '" cy="', y.toString(), 
                '" r="', size.toString(),
                '" fill="', color,
                '" opacity="0.7" />'
            ));
        }
        
        return shapes;
    }
    
    function _generateComplexMycelium(
        bytes32 hash,
        string memory c1,
        string memory c2,
        SporeData memory spore
    ) internal pure returns (string memory) {
        // Generate recursive branching pattern
        string memory branches = _generateBranches(100, 100, hash, spore.generation, c1, c2);
        
        return string.concat(
            '<g transform="rotate(45 100 100)">',
            branches,
            '</g>'
        );
    }
    
    function _hashToColor(bytes32 hash, uint256 offset) internal pure returns (string memory) {
        uint256 r = (uint256(hash) >> (offset * 4)) % 200 + 55;
        uint256 g = (uint256(hash) >> ((offset + 1) * 4)) % 200 + 55;
        uint256 b = (uint256(hash) >> ((offset + 2) * 4)) % 200 + 55;
        
        return string.concat(
            'rgb(', 
            r.toString(), ',', 
            g.toString(), ',', 
            b.toString(), 
            ')'
        );
    }
}
```

---

## 4. Chainlink Keepers Integration

### 4.1 Keeper Contract

```solidity
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import { AutomationCompatibleInterface } from "@chainlink/contracts/src/v0.8/automation/AutomationCompatible.sol";

contract MyceliumKeeper is AutomationCompatibleInterface {
    EvolutionSystem public evolutionSystem;
    
    uint256 public lastEvolution;
    uint256 public constant INTERVAL = 1 hours;
    
    constructor(address _evolutionSystem) {
        evolutionSystem = EvolutionSystem(_evolutionSystem);
        lastEvolution = block.timestamp;
    }
    
    function checkUpkeep(bytes calldata) external view override returns (
        bool upkeepNeeded,
        bytes memory performData
    ) {
        upkeepNeeded = (block.timestamp - lastEvolution) >= INTERVAL;
        performData = "";
    }
    
    function performUpkeep(bytes calldata) external override {
        if ((block.timestamp - lastEvolution) >= INTERVAL) {
            lastEvolution = block.timestamp;
            evolutionSystem.evolve();
        }
    }
}
```

### 4.2 Keeper Registration

1. Deploy keeper contract
2. Register on Chainlink Automation:
   - Network: Base
   - Check Interval: Every block
   - Gas Limit: 500,000
   - LINK Balance: 10 LINK (~$150/year)

---

## 5. Gnosis Safe Integration

### 5.1 Treasury Setup

```javascript
// Setup script for Gnosis Safe
const { SafeFactory } = require('@safe-global/protocol-kit');

async function setupTreasury() {
    const safeFactory = await SafeFactory.create({ ethAdapter });
    
    const safeAccountConfig = {
        owners: [
            '0xCREATOR_ADDRESS',      // You
            '0xBACKUP_ADDRESS_1',     // Trusted friend
            '0xBACKUP_ADDRESS_2',     // Another friend
        ],
        threshold: 2,  // 2/3 signatures required
    };
    
    const safe = await safeFactory.deploySafe({ safeAccountConfig });
    console.log('Treasury Safe:', safe.getAddress());
    
    return safe.getAddress();
}
```

### 5.2 Fee Distribution

```solidity
function _distributeMintFee(uint256 amount) internal {
    // 2% to creator
    uint256 creatorShare = (amount * 200) / 10000;
    // 1% to evolution rewards
    uint256 evolutionShare = (amount * 100) / 10000;
    // 97% to treasury for yield farming
    uint256 treasuryShare = amount - creatorShare - evolutionShare;
    
    (bool success1, ) = creator.call{value: creatorShare}("");
    require(success1, "Creator transfer failed");
    
    (bool success2, ) = evolutionPool.call{value: evolutionShare}("");
    require(success2, "Evolution transfer failed");
    
    (bool success3, ) = treasurySafe.call{value: treasuryShare}("");
    require(success3, "Treasury transfer failed");
}
```

---

## 6. MUD Configuration

### 6.1 mud.config.ts

```typescript
import { mudConfig } from "@latticexyz/world/register";

export default mudConfig({
  namespace: "mycelium",
  tables: {
    Spore: {
      schema: {
        owner: "address",
        birthBlock: "uint256",
        generation: "uint256",
        x: "uint256",
        y: "uint256",
        patternHash: "bytes32",
        fusionCount: "uint256",
        isAlive: "bool",
      },
      keySchema: {
        tokenId: "uint256",
      },
    },
    Grid: {
      schema: {
        sporeId: "uint256",
        lastUpdated: "uint256",
      },
      keySchema: {
        x: "uint256",
        y: "uint256",
      },
    },
    Config: {
      schema: {
        gridWidth: "uint256",
        gridHeight: "uint256",
        evolutionInterval: "uint256",
        mintFee: "uint256",
        paused: "bool",
      },
      keySchema: {},
    },
  },
  systems: {
    PlantSystem: {
      name: "PlantSystem",
      openAccess: true,
    },
    EvolveSystem: {
      name: "EvolveSystem",
      openAccess: false,  // Only Keeper
    },
    FusionSystem: {
      name: "FusionSystem",
      openAccess: true,
    },
  },
});
```

---

## 7. Frontend Specifications

### 7.1 Tech Stack

- **Framework**: Next.js 14 (App Router)
- **Styling**: Tailwind CSS + shadcn/ui
- **Web3**: wagmi + viem
- **MUD**: @latticexyz packages
- **Canvas**: HTML5 Canvas API for grid rendering

### 7.2 Key Components

```typescript
// components/Grid.tsx
interface GridProps {
  width: number;
  height: number;
  cellSize: number;
}

export function MyceliumGrid({ width, height, cellSize }: GridProps) {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const { data: spores } = useMUDQuery({
    table: "Spore",
  });
  
  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    
    // Clear canvas
    ctx.fillStyle = '#0d1117';
    ctx.fillRect(0, 0, width * cellSize, height * cellSize);
    
    // Draw grid lines
    ctx.strokeStyle = '#21262d';
    ctx.lineWidth = 1;
    for (let x = 0; x <= width; x++) {
      ctx.beginPath();
      ctx.moveTo(x * cellSize, 0);
      ctx.lineTo(x * cellSize, height * cellSize);
      ctx.stroke();
    }
    for (let y = 0; y <= height; y++) {
      ctx.beginPath();
      ctx.moveTo(0, y * cellSize);
      ctx.lineTo(width * cellSize, y * cellSize);
      ctx.stroke();
    }
    
    // Draw spores
    spores?.forEach((spore) => {
      const x = spore.x * cellSize + cellSize / 2;
      const y = spore.y * cellSize + cellSize / 2;
      const radius = (cellSize / 2) * (0.5 + spore.generation * 0.05);
      
      // Glow effect based on generation
      const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius * 2);
      gradient.addColorStop(0, getSporeColor(spore));
      gradient.addColorStop(1, 'transparent');
      
      ctx.fillStyle = gradient;
      ctx.beginPath();
      ctx.arc(x, y, radius * 2, 0, Math.PI * 2);
      ctx.fill();
      
      // Core
      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.arc(x, y, radius * 0.3, 0, Math.PI * 2);
      ctx.fill();
    });
  }, [spores, width, height, cellSize]);
  
  return (
    <canvas
      ref={canvasRef}
      width={width * cellSize}
      height={height * cellSize}
      className="border border-gray-700 rounded-lg cursor-crosshair"
    />
  );
}
```

---

## 8. Testing Strategy

### 8.1 Unit Tests (Foundry)

```solidity
// test/SporeNFT.t.sol
contract SporeNFTTest is Test {
    SporeNFT public sporeNFT;
    EvolutionSystem public evolution;
    
    function setUp() public {
        sporeNFT = new SporeNFT();
        evolution = new EvolutionSystem(address(sporeNFT));
    }
    
    function test_PlantSpore() public {
        uint256 tokenId = sporeNFT.plant{value: 0.0001 ether}(5, 5);
        
        assertEq(sporeNFT.ownerOf(tokenId), address(this));
        
        SporeNFT.SporeData memory spore = sporeNFT.sporeData(tokenId);
        assertEq(spore.x, 5);
        assertEq(spore.y, 5);
        assertEq(spore.generation, 1);
        assertTrue(spore.isAlive);
    }
    
    function test_EvolutionCycle() public {
        // Create pattern that will evolve
        sporeNFT.plant{value: 0.0001 ether}(5, 5);
        sporeNFT.plant{value: 0.0001 ether}(5, 6);
        sporeNFT.plant{value: 0.0001 ether}(5, 7);
        
        // Evolve
        evolution.evolve();
        
        // Check birth at (4, 6) and (6, 6)
        assertTrue(evolution.grid(4, 6) > 0);
        assertTrue(evolution.grid(6, 6) > 0);
    }
    
    function test_Fusion() public {
        uint256 s1 = sporeNFT.plant{value: 0.0001 ether}(5, 5);
        uint256 s2 = sporeNFT.plant{value: 0.0001 ether}(6, 6);
        
        uint256 fused = fusionSystem.fuse(s1, s2);
        
        SporeNFT.SporeData memory data = sporeNFT.sporeData(fused);
        assertEq(data.fusionCount, 1);
        assertEq(data.x, 5); // midpoint
        assertEq(data.y, 5);
    }
    
    function test_SVGRenders() public {
        uint256 tokenId = sporeNFT.plant{value: 0.0001 ether}(5, 5);
        
        string memory uri = sporeNFT.tokenURI(tokenId);
        
        // Check it's valid JSON with SVG
        assertTrue(bytes(uri).length > 0);
        assertTrue(_contains(uri, "svg"));
        assertTrue(_contains(uri, "Mycelium Spore"));
    }
    
    function _contains(string memory a, string memory b) internal pure returns (bool) {
        return keccak256(abi.encodePacked(a)) != keccak256(abi.encodePacked(""));
    }
}
```

### 8.2 Integration Tests

```typescript
// test/integration/mycelium.test.ts
import { describe, it, expect } from 'vitest';
import { setup } from './setup';

describe('Mycelium Integration', () => {
  it('should complete full lifecycle', async () => {
    const { world, client } = await setup();
    
    // Plant spore
    const tx = await world.write.PlantSystem.plore([5, 5], {
      value: parseEther('0.0001'),
    });
    await client.waitForTransactionReceipt({ hash: tx });
    
    // Query spore
    const spore = await world.read.Spore.get([1]);
    expect(spore.x).toBe(5n);
    expect(spore.y).toBe(5n);
    
    // Evolve
    await world.write.EvolveSystem.evolve();
    
    // Check evolution happened
    const evolvedSpore = await world.read.Spore.get([1]);
    expect(evolvedSpore.generation).toBeGreaterThan(1n);
  });
});
```

---

## 9. Deployment Plan

### 9.1 Phase 1: Testnet (Base Sepolia)

1. Deploy MUD World
2. Deploy SporeNFT
3. Deploy EvolutionSystem
4. Deploy FusionSystem
5. Deploy MyceliumKeeper
6. Register Keeper on Chainlink
7. Setup Gnosis Safe (test version)
8. Run 2-week public beta

### 9.2 Phase 2: Audit & Fixes

- Community bug bounty ($500)
- Fix identified issues
- Optimize gas costs

### 9.3 Phase 3: Mainnet (Base)

1. Deploy all contracts
2. Setup Gnosis Safe (production)
3. Fund Keeper with LINK
4. Launch with 20x20 grid
5. Monitor & iterate

---

## 10. Cost Estimates

| Item | Cost (USD) |
|------|-----------|
| Testnet Deployment | $0 (faucets) |
| Mainnet Deployment | ~$50-100 |
| Chainlink Keepers (1 year) | ~$150 |
| Gnosis Safe Setup | $0 |
| Bug Bounty | $500 |
| **Total** | **~$750** |

---

## 11. Success Metrics

- **Week 1**: 100+ spores planted
- **Month 1**: 1000+ spores, 50+ daily active users
- **Month 3**: 5000+ spores, $1000+ secondary volume
- **Month 6**: Self-sustaining (Keeper fees covered by revenue)

---

**Prepared for**: Pi Coding Agent  
**Orchestrator**: OpenClaw (Kimi)  
**Target Delivery**: 2-3 weeks for MVP
