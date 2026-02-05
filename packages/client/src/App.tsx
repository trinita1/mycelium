import { useCallback, useMemo, useState } from "react";
import { useAccount } from "wagmi";
import { Header } from "./components/Header";
import { GridCanvas } from "./components/GridCanvas";
import { SporeCard } from "./components/SporeCard";
import { GameControls } from "./components/GameControls";
import { useGrid } from "./hooks/useGrid";
import { useGameActions, type TxStatus } from "./hooks/useGameActions";
import type { GameAction, GridSpore } from "./types";

export default function App() {
  const { address } = useAccount();
  const { spores, loading, refetch } = useGrid();
  const {
    plant,
    evolve,
    evolveDev,
    fuse,
    status,
    error,
    lastAction,
  } = useGameActions();

  // ── UI state ──────────────────────────────────────────
  const [action, setAction] = useState<GameAction>("plant");
  const [selectedSporeId, setSelectedSporeId] = useState<bigint | null>(null);
  const [fusionTarget, setFusionTarget] = useState<bigint | null>(null);

  // ── Derived data ──────────────────────────────────────
  const allSpores = useMemo(() => Array.from(spores.values()), [spores]);
  const totalSpores = allSpores.length;
  const aliveSpores = allSpores.filter((s) => s.data.isAlive).length;

  const selectedSpore: GridSpore | undefined = useMemo(() => {
    if (selectedSporeId === null) return undefined;
    return allSpores.find((s) => s.tokenId === selectedSporeId);
  }, [allSpores, selectedSporeId]);

  const fusionSpore: GridSpore | undefined = useMemo(() => {
    if (fusionTarget === null) return undefined;
    return allSpores.find((s) => s.tokenId === fusionTarget);
  }, [allSpores, fusionTarget]);

  const canFuse =
    selectedSporeId !== null &&
    fusionTarget !== null &&
    selectedSporeId !== fusionTarget;

  // ── Handlers ──────────────────────────────────────────
  const handleCellClick = useCallback(
    (x: number, y: number) => {
      if (action === "plant" && address) {
        plant(x, y);
      }
    },
    [action, address, plant]
  );

  const handleSporeClick = useCallback(
    (tokenId: bigint, _x: number, _y: number) => {
      if (action === "fuse") {
        // If nothing selected yet, select as first spore
        if (selectedSporeId === null) {
          setSelectedSporeId(tokenId);
        } else if (selectedSporeId === tokenId) {
          // Deselect
          setSelectedSporeId(null);
          setFusionTarget(null);
        } else {
          // Select as fusion target
          setFusionTarget(tokenId);
        }
      } else {
        // Select mode: show details
        setSelectedSporeId(tokenId);
        setFusionTarget(null);
      }
    },
    [action, selectedSporeId]
  );

  const handleFuse = useCallback(() => {
    if (selectedSporeId !== null && fusionTarget !== null) {
      fuse(selectedSporeId, fusionTarget);
    }
  }, [selectedSporeId, fusionTarget, fuse]);

  const handleSetAction = useCallback((a: GameAction) => {
    setAction(a);
    if (a !== "fuse") {
      setFusionTarget(null);
    }
  }, []);

  // ── Render ────────────────────────────────────────────
  return (
    <div className="app">
      <Header totalSpores={totalSpores} aliveSpores={aliveSpores} />

      <main className="main">
        {/* Grid */}
        <section className="main__grid">
          {loading ? (
            <div className="loading-screen">
              <div className="spinner spinner--lg" />
              <p>Loading the mycelium…</p>
            </div>
          ) : (
            <GridCanvas
              spores={spores}
              selectedSporeId={selectedSporeId}
              fusionTarget={fusionTarget}
              action={action}
              onCellClick={handleCellClick}
              onSporeClick={handleSporeClick}
            />
          )}
        </section>

        {/* Sidebar */}
        <aside className="main__sidebar">
          <GameControls
            action={action}
            setAction={handleSetAction}
            onEvolve={evolve}
            onEvolveDev={evolveDev}
            onFuse={handleFuse}
            canFuse={canFuse}
            txStatus={status as TxStatus}
            txError={error}
            lastAction={lastAction}
          />

          {/* Selected spore details */}
          {selectedSpore && (
            <div className="sidebar-section">
              <h3 className="sidebar-section__title">Selected</h3>
              <SporeCard
                tokenId={selectedSpore.tokenId}
                data={selectedSpore.data}
                isSelected
              />
            </div>
          )}

          {/* Fusion target */}
          {fusionSpore && (
            <div className="sidebar-section">
              <h3 className="sidebar-section__title">Fusion Target</h3>
              <SporeCard
                tokenId={fusionSpore.tokenId}
                data={fusionSpore.data}
                isFusionTarget
              />
            </div>
          )}
        </aside>
      </main>
    </div>
  );
}
