import { useCallback, useState } from "react";
import {
  useWriteContract,
  useWaitForTransactionReceipt,
  useAccount,
} from "wagmi";
import { CONTRACTS, MINT_FEE } from "../config/contracts";

export type TxStatus = "idle" | "pending" | "confirming" | "success" | "error";

interface GameActionResult {
  status: TxStatus;
  error: string | null;
  txHash: `0x${string}` | undefined;
}

export function useGameActions() {
  const { address } = useAccount();
  const [lastAction, setLastAction] = useState<string>("");

  const {
    writeContract,
    data: txHash,
    isPending,
    error: writeError,
    reset,
  } = useWriteContract();

  const { isLoading: isConfirming, isSuccess } =
    useWaitForTransactionReceipt({
      hash: txHash,
    });

  // ── Plant ──────────────────────────────────────────────
  const plant = useCallback(
    (x: number, y: number) => {
      if (!address) return;
      setLastAction(`Planting at (${x}, ${y})`);
      reset();
      writeContract({
        ...CONTRACTS.plantSystem,
        functionName: "plant",
        args: [BigInt(x), BigInt(y)],
        value: MINT_FEE,
      });
    },
    [address, writeContract, reset]
  );

  // ── Evolve ─────────────────────────────────────────────
  const evolve = useCallback(() => {
    if (!address) return;
    setLastAction("Triggering evolution");
    reset();
    writeContract({
      ...CONTRACTS.evolveSystem,
      functionName: "evolve",
    });
  }, [address, writeContract, reset]);

  // ── Evolve Dev (skip time check) ──────────────────────
  const evolveDev = useCallback(() => {
    if (!address) return;
    setLastAction("Triggering dev evolution");
    reset();
    writeContract({
      ...CONTRACTS.evolveSystem,
      functionName: "evolveDev",
    });
  }, [address, writeContract, reset]);

  // ── Fuse ───────────────────────────────────────────────
  const fuse = useCallback(
    (spore1: bigint, spore2: bigint) => {
      if (!address) return;
      setLastAction(`Fusing #${spore1} + #${spore2}`);
      reset();
      writeContract({
        ...CONTRACTS.fusionSystem,
        functionName: "fuse",
        args: [spore1, spore2],
      });
    },
    [address, writeContract, reset]
  );

  // ── Derived status ────────────────────────────────────
  let status: TxStatus = "idle";
  if (isPending) status = "pending";
  else if (isConfirming) status = "confirming";
  else if (isSuccess) status = "success";
  else if (writeError) status = "error";

  const result: GameActionResult = {
    status,
    error: writeError ? (writeError as Error).message : null,
    txHash,
  };

  return {
    plant,
    evolve,
    evolveDev,
    fuse,
    lastAction,
    ...result,
  };
}
