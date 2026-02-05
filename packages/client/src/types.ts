export interface SporeData {
  owner: `0x${string}`;
  birthBlock: bigint;
  generation: bigint;
  x: bigint;
  y: bigint;
  patternHash: `0x${string}`;
  fusionCount: bigint;
  isAlive: boolean;
}

export interface GridCell {
  sporeId: bigint;
  lastUpdated: bigint;
}

export interface GridSpore {
  tokenId: bigint;
  data: SporeData;
}

export type GameAction = "plant" | "select" | "fuse";

export interface SelectedSpore {
  tokenId: bigint;
  data: SporeData;
  svgContent?: string;
}
