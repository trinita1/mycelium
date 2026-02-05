# 🍄 Mycelium Client

React frontend for the Mycelium on-chain cellular automaton game on Base Sepolia.

## Quick Start

```bash
# 1. Install dependencies
npm install

# 2. Copy env and configure
cp .env.example .env
# Edit .env with your contract addresses + WalletConnect project ID

# 3. Run dev server
npm run dev
```

Open [http://localhost:3000](http://localhost:3000)

## Architecture

```
src/
├── config/          # Wagmi config, contract ABIs & addresses
│   ├── abis.ts      # PlantSystem, EvolveSystem, FusionSystem, RenderSystem ABIs
│   ├── contracts.ts  # Addresses + game constants
│   └── wagmi.ts      # Wagmi + RainbowKit setup
├── components/      # React components
│   ├── GridCanvas.tsx    # 20×20 HTML Canvas grid renderer
│   ├── SporeCard.tsx     # Spore detail card with on-chain SVG
│   ├── GameControls.tsx  # Plant/Evolve/Fuse action buttons
│   ├── WalletConnect.tsx # RainbowKit wallet button
│   └── Header.tsx        # Top bar with stats
├── hooks/           # Custom React hooks
│   ├── useGrid.ts           # Batch-reads full 20×20 grid + spore data
│   ├── useGameActions.ts    # plant(), evolve(), fuse() write calls
│   ├── useEvolutionTimer.ts # Countdown to next evolution
│   └── useSporeSVG.ts       # Fetch on-chain SVG for a spore
├── utils/           # Helpers
│   ├── colors.ts    # Hash→color derivation (mirrors RenderSystem)
│   └── format.ts    # Address shortening, ETH formatting, time
├── types.ts         # SporeData, GridCell, etc.
├── App.tsx          # Main app with grid + sidebar layout
├── main.tsx         # Entry point with providers
└── index.css        # Dark theme CSS
```

## Features

### 🌱 Plant Spores
Click any empty cell on the grid to plant a spore (costs 0.0001 ETH).

### 🧬 Evolve
Trigger Conway's Game of Life evolution cycle. Time-gated to 1 hour intervals (or use Dev mode on testnet).

### 🔥 Fuse
Select two of your spores within Manhattan distance 2 to merge them into a higher-generation spore.

### 🎨 Visual Feedback
- **Simple spores** (complexity < 5): Pulsing circles
- **Geometric spores** (5-15): Ringed patterns with radial ticks
- **Complex spores** (15+): Mycelium branch networks
- Glow effects, selection highlights, hover states
- On-chain SVG preview in spore cards (via RenderSystem)

## Contract Integration

| Action | Contract | Function |
|--------|----------|----------|
| Plant | PlantSystem | `plant(x, y)` payable |
| Get Spore | PlantSystem | `getSpore(tokenId)` view |
| Get Grid Cell | PlantSystem | `getGridCell(x, y)` view |
| Evolve | EvolveSystem | `evolve()` |
| Evolve (dev) | EvolveSystem | `evolveDev()` |
| Fuse | FusionSystem | `fuse(spore1, spore2)` |
| Get SVG | RenderSystem | `generateSVG(tokenId)` view |

### Events Watched
- `SporePlanted` → refresh grid
- `GlobalEvolution` → refresh grid
- `Fusion` → refresh grid

## Configuration

Set contract addresses in `.env`:

```bash
VITE_PLANT_SYSTEM_ADDRESS=0x...
VITE_EVOLVE_SYSTEM_ADDRESS=0x...
VITE_FUSION_SYSTEM_ADDRESS=0x...
VITE_RENDER_SYSTEM_ADDRESS=0x...
VITE_WALLETCONNECT_PROJECT_ID=your-project-id
```

## Tech Stack

- **React 18** + TypeScript
- **Vite** for bundling
- **wagmi v2** + **viem** for Ethereum interaction
- **RainbowKit** for wallet connection
- **HTML5 Canvas** for grid rendering
- **Base Sepolia** (chain ID 84532)

## Build

```bash
npm run build    # Output in dist/
npm run preview  # Preview production build
```
