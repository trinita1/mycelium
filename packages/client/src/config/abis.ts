/**
 * Contract ABIs for Mycelium systems
 * Derived from the Solidity contracts in src/systems/
 */

export const PlantSystemABI = [
  {
    type: "function",
    name: "plant",
    inputs: [
      { name: "x", type: "uint256", internalType: "uint256" },
      { name: "y", type: "uint256", internalType: "uint256" },
    ],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "payable",
  },
  {
    type: "function",
    name: "getSpore",
    inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
    outputs: [
      {
        name: "",
        type: "tuple",
        internalType: "struct SporeData",
        components: [
          { name: "owner", type: "address", internalType: "address" },
          { name: "birthBlock", type: "uint256", internalType: "uint256" },
          { name: "generation", type: "uint256", internalType: "uint256" },
          { name: "x", type: "uint256", internalType: "uint256" },
          { name: "y", type: "uint256", internalType: "uint256" },
          { name: "patternHash", type: "bytes32", internalType: "bytes32" },
          { name: "fusionCount", type: "uint256", internalType: "uint256" },
          { name: "isAlive", type: "bool", internalType: "bool" },
        ],
      },
    ],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "getGridCell",
    inputs: [
      { name: "x", type: "uint256", internalType: "uint256" },
      { name: "y", type: "uint256", internalType: "uint256" },
    ],
    outputs: [
      {
        name: "",
        type: "tuple",
        internalType: "struct GridData",
        components: [
          { name: "sporeId", type: "uint256", internalType: "uint256" },
          { name: "lastUpdated", type: "uint256", internalType: "uint256" },
        ],
      },
    ],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "totalSpores",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "GRID_WIDTH",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "GRID_HEIGHT",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "MINT_FEE",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "event",
    name: "SporePlanted",
    inputs: [
      { name: "tokenId", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "owner", type: "address", indexed: true, internalType: "address" },
      { name: "x", type: "uint256", indexed: false, internalType: "uint256" },
      { name: "y", type: "uint256", indexed: false, internalType: "uint256" },
    ],
  },
  {
    type: "error",
    name: "PositionOccupied",
    inputs: [
      { name: "x", type: "uint256", internalType: "uint256" },
      { name: "y", type: "uint256", internalType: "uint256" },
    ],
  },
  {
    type: "error",
    name: "OutOfBounds",
    inputs: [
      { name: "x", type: "uint256", internalType: "uint256" },
      { name: "y", type: "uint256", internalType: "uint256" },
    ],
  },
  {
    type: "error",
    name: "InsufficientFee",
    inputs: [
      { name: "sent", type: "uint256", internalType: "uint256" },
      { name: "required", type: "uint256", internalType: "uint256" },
    ],
  },
] as const;

export const EvolveSystemABI = [
  {
    type: "function",
    name: "evolve",
    inputs: [],
    outputs: [],
    stateMutability: "nonpayable",
  },
  {
    type: "function",
    name: "evolveDev",
    inputs: [],
    outputs: [],
    stateMutability: "nonpayable",
  },
  {
    type: "function",
    name: "getLastEvolutionTime",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "canEvolve",
    inputs: [],
    outputs: [{ name: "", type: "bool", internalType: "bool" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "EVOLUTION_INTERVAL",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "event",
    name: "GlobalEvolution",
    inputs: [
      { name: "blockNumber", type: "uint256", indexed: false, internalType: "uint256" },
      { name: "timestamp", type: "uint256", indexed: false, internalType: "uint256" },
    ],
  },
  {
    type: "event",
    name: "SporeEvolved",
    inputs: [
      { name: "tokenId", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "newGeneration", type: "uint256", indexed: false, internalType: "uint256" },
    ],
  },
  {
    type: "event",
    name: "SporeBirth",
    inputs: [
      { name: "tokenId", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "x", type: "uint256", indexed: false, internalType: "uint256" },
      { name: "y", type: "uint256", indexed: false, internalType: "uint256" },
    ],
  },
  {
    type: "event",
    name: "SporeDeath",
    inputs: [
      { name: "tokenId", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "x", type: "uint256", indexed: false, internalType: "uint256" },
      { name: "y", type: "uint256", indexed: false, internalType: "uint256" },
    ],
  },
  {
    type: "error",
    name: "EvolutionTooEarly",
    inputs: [{ name: "timeRemaining", type: "uint256", internalType: "uint256" }],
  },
] as const;

export const FusionSystemABI = [
  {
    type: "function",
    name: "fuse",
    inputs: [
      { name: "spore1", type: "uint256", internalType: "uint256" },
      { name: "spore2", type: "uint256", internalType: "uint256" },
    ],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "nonpayable",
  },
  {
    type: "function",
    name: "canFuse",
    inputs: [
      { name: "spore1", type: "uint256", internalType: "uint256" },
      { name: "spore2", type: "uint256", internalType: "uint256" },
    ],
    outputs: [
      { name: "", type: "bool", internalType: "bool" },
      { name: "", type: "string", internalType: "string" },
    ],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "FUSION_DISTANCE",
    inputs: [],
    outputs: [{ name: "", type: "uint256", internalType: "uint256" }],
    stateMutability: "view",
  },
  {
    type: "event",
    name: "Fusion",
    inputs: [
      { name: "spore1", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "spore2", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "newSpore", type: "uint256", indexed: true, internalType: "uint256" },
      { name: "owner", type: "address", indexed: false, internalType: "address" },
    ],
  },
  {
    type: "error",
    name: "NotSporeOwner",
    inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
  },
  { type: "error", name: "SameSpore", inputs: [] },
  {
    type: "error",
    name: "SporesTooFar",
    inputs: [{ name: "distance", type: "uint256", internalType: "uint256" }],
  },
  {
    type: "error",
    name: "SporeNotAlive",
    inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
  },
  {
    type: "error",
    name: "PositionOccupied",
    inputs: [
      { name: "x", type: "uint256", internalType: "uint256" },
      { name: "y", type: "uint256", internalType: "uint256" },
    ],
  },
] as const;

export const RenderSystemABI = [
  {
    type: "function",
    name: "generateSVG",
    inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
    outputs: [{ name: "", type: "string", internalType: "string" }],
    stateMutability: "view",
  },
  {
    type: "function",
    name: "generateJSON",
    inputs: [{ name: "tokenId", type: "uint256", internalType: "uint256" }],
    outputs: [{ name: "", type: "string", internalType: "string" }],
    stateMutability: "view",
  },
] as const;
