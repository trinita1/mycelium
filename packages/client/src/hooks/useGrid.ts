import { useCallback, useEffect, useState } from "react";
import { useReadContracts, useWatchContractEvent } from "wagmi";
import { CONTRACTS, GRID_WIDTH, GRID_HEIGHT } from "../config/contracts";
import type { GridSpore, SporeData } from "../types";

/**
 * Reads the full 20x20 grid and all spore data.
 *
 * Strategy:
 *  1. Batch-read all 400 grid cells to find which have spores (sporeId != 0)
 *  2. For every non-empty cell, read the SporeData
 *  3. Re-poll when SporePlanted / GlobalEvolution / Fusion events fire
 */
export function useGrid() {
  const [spores, setSpores] = useState<Map<string, GridSpore>>(new Map());
  const [loading, setLoading] = useState(true);

  // Build 400 grid-cell read calls
  const gridCalls = [];
  for (let x = 0; x < GRID_WIDTH; x++) {
    for (let y = 0; y < GRID_HEIGHT; y++) {
      gridCalls.push({
        ...CONTRACTS.plantSystem,
        functionName: "getGridCell" as const,
        args: [BigInt(x), BigInt(y)] as const,
      });
    }
  }

  const {
    data: gridData,
    refetch: refetchGrid,
    isLoading: gridLoading,
  } = useReadContracts({
    contracts: gridCalls,
    query: {
      refetchInterval: 30_000, // poll every 30s as fallback
    },
  });

  // Parse grid results into spore reads
  const sporeCalls: Array<{
    address: typeof CONTRACTS.plantSystem.address;
    abi: typeof CONTRACTS.plantSystem.abi;
    functionName: "getSpore";
    args: readonly [bigint];
  }> = [];
  const sporePositions: Array<{ x: number; y: number; tokenId: bigint }> = [];

  if (gridData) {
    for (let i = 0; i < gridData.length; i++) {
      const result = gridData[i];
      if (result.status === "success" && result.result) {
        const cell = result.result as { sporeId: bigint; lastUpdated: bigint };
        if (cell.sporeId > 0n) {
          const x = Math.floor(i / GRID_HEIGHT);
          const y = i % GRID_HEIGHT;
          sporePositions.push({ x, y, tokenId: cell.sporeId });
          sporeCalls.push({
            ...CONTRACTS.plantSystem,
            functionName: "getSpore",
            args: [cell.sporeId] as const,
          });
        }
      }
    }
  }

  const {
    data: sporeData,
    refetch: refetchSpores,
    isLoading: sporesLoading,
  } = useReadContracts({
    contracts: sporeCalls,
    query: {
      enabled: sporeCalls.length > 0,
    },
  });

  // Combine grid + spore data
  useEffect(() => {
    if (!sporeData) {
      if (!gridLoading) setLoading(false);
      return;
    }

    const newMap = new Map<string, GridSpore>();
    for (let i = 0; i < sporeData.length; i++) {
      const result = sporeData[i];
      if (result.status === "success" && result.result) {
        const pos = sporePositions[i];
        const key = `${pos.x},${pos.y}`;
        newMap.set(key, {
          tokenId: pos.tokenId,
          data: result.result as unknown as SporeData,
        });
      }
    }
    setSpores(newMap);
    setLoading(false);
  }, [sporeData, gridData]);

  // Watch for events and re-fetch
  useWatchContractEvent({
    ...CONTRACTS.plantSystem,
    eventName: "SporePlanted",
    onLogs: () => {
      refetchGrid();
    },
  });

  useWatchContractEvent({
    ...CONTRACTS.evolveSystem,
    eventName: "GlobalEvolution",
    onLogs: () => {
      refetchGrid();
    },
  });

  useWatchContractEvent({
    ...CONTRACTS.fusionSystem,
    eventName: "Fusion",
    onLogs: () => {
      refetchGrid();
    },
  });

  const refetch = useCallback(() => {
    refetchGrid();
    if (sporeCalls.length > 0) refetchSpores();
  }, [refetchGrid, refetchSpores, sporeCalls.length]);

  return {
    spores,
    loading: loading || gridLoading || sporesLoading,
    refetch,
  };
}
