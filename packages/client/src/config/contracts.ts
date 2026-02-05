import { type Address } from "viem";
import { baseSepolia } from "viem/chains";
import {
  PlantSystemABI,
  EvolveSystemABI,
  FusionSystemABI,
  RenderSystemABI,
} from "./abis";

/**
 * Contract addresses on Base Sepolia
 *
 * Update these after deployment:
 *   1. Deploy with `forge create` or `mud deploy`
 *   2. Copy addresses here
 *   3. Or set via environment variables (VITE_PLANT_SYSTEM_ADDRESS, etc.)
 */

const env = (key: string, fallback: string): Address =>
  (import.meta.env[key] as Address) ?? (fallback as Address);

export const CHAIN = baseSepolia;
export const CHAIN_ID = baseSepolia.id; // 84532

export const CONTRACT_ADDRESSES = {
  plantSystem: env(
    "VITE_PLANT_SYSTEM_ADDRESS",
    "0x0000000000000000000000000000000000000000"
  ),
  evolveSystem: env(
    "VITE_EVOLVE_SYSTEM_ADDRESS",
    "0x0000000000000000000000000000000000000000"
  ),
  fusionSystem: env(
    "VITE_FUSION_SYSTEM_ADDRESS",
    "0x0000000000000000000000000000000000000000"
  ),
  renderSystem: env(
    "VITE_RENDER_SYSTEM_ADDRESS",
    "0x0000000000000000000000000000000000000000"
  ),
} as const;

export const CONTRACTS = {
  plantSystem: {
    address: CONTRACT_ADDRESSES.plantSystem,
    abi: PlantSystemABI,
  },
  evolveSystem: {
    address: CONTRACT_ADDRESSES.evolveSystem,
    abi: EvolveSystemABI,
  },
  fusionSystem: {
    address: CONTRACT_ADDRESSES.fusionSystem,
    abi: FusionSystemABI,
  },
  renderSystem: {
    address: CONTRACT_ADDRESSES.renderSystem,
    abi: RenderSystemABI,
  },
} as const;

/** Game constants (mirrored from contracts) */
export const GRID_WIDTH = 20;
export const GRID_HEIGHT = 20;
export const MINT_FEE = 100_000_000_000_000n; // 0.0001 ETH in wei
export const EVOLUTION_INTERVAL = 3600; // 1 hour in seconds
export const FUSION_DISTANCE = 2;
