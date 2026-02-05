import { useEffect, useState } from "react";
import { useReadContract } from "wagmi";
import { CONTRACTS, EVOLUTION_INTERVAL } from "../config/contracts";

/**
 * Tracks time until next evolution is available.
 */
export function useEvolutionTimer() {
  const [countdown, setCountdown] = useState<number>(0);
  const [canEvolve, setCanEvolve] = useState(false);

  const { data: lastEvolutionTime } = useReadContract({
    ...CONTRACTS.evolveSystem,
    functionName: "getLastEvolutionTime",
    query: {
      refetchInterval: 10_000,
    },
  });

  useEffect(() => {
    if (lastEvolutionTime === undefined) return;

    const update = () => {
      const now = Math.floor(Date.now() / 1000);
      const nextEvolution =
        Number(lastEvolutionTime) + EVOLUTION_INTERVAL;
      const remaining = nextEvolution - now;

      if (remaining <= 0) {
        setCountdown(0);
        setCanEvolve(true);
      } else {
        setCountdown(remaining);
        setCanEvolve(false);
      }
    };

    update();
    const interval = setInterval(update, 1000);
    return () => clearInterval(interval);
  }, [lastEvolutionTime]);

  return { countdown, canEvolve, lastEvolutionTime };
}
