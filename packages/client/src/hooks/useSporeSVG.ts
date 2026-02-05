import { useReadContract } from "wagmi";
import { CONTRACTS } from "../config/contracts";

/**
 * Fetch the on-chain SVG for a given spore tokenId.
 */
export function useSporeSVG(tokenId: bigint | undefined) {
  const { data: svg, isLoading } = useReadContract({
    ...CONTRACTS.renderSystem,
    functionName: "generateSVG",
    args: tokenId !== undefined ? [tokenId] : undefined,
    query: {
      enabled: tokenId !== undefined && tokenId > 0n,
    },
  });

  return {
    svg: svg as string | undefined,
    loading: isLoading,
  };
}
