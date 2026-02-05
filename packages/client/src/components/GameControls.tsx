import { useAccount } from "wagmi";
import { useEvolutionTimer } from "../hooks/useEvolutionTimer";
import { formatCountdown } from "../utils/format";
import type { GameAction } from "../types";
import type { TxStatus } from "../hooks/useGameActions";

interface GameControlsProps {
  action: GameAction;
  setAction: (a: GameAction) => void;
  onEvolve: () => void;
  onEvolveDev: () => void;
  onFuse: () => void;
  canFuse: boolean;
  txStatus: TxStatus;
  txError: string | null;
  lastAction: string;
}

export function GameControls({
  action,
  setAction,
  onEvolve,
  onEvolveDev,
  onFuse,
  canFuse,
  txStatus,
  txError,
  lastAction,
}: GameControlsProps) {
  const { isConnected } = useAccount();
  const { countdown, canEvolve } = useEvolutionTimer();

  return (
    <div className="game-controls">
      <h2 className="game-controls__title">🍄 Controls</h2>

      {/* Mode Selector */}
      <div className="control-group">
        <label className="control-group__label">Mode</label>
        <div className="btn-group">
          <button
            className={`btn btn--sm ${action === "plant" ? "btn--primary active" : "btn--ghost"}`}
            onClick={() => setAction("plant")}
            disabled={!isConnected}
          >
            🌱 Plant
          </button>
          <button
            className={`btn btn--sm ${action === "select" ? "btn--primary active" : "btn--ghost"}`}
            onClick={() => setAction("select")}
          >
            👆 Select
          </button>
          <button
            className={`btn btn--sm ${action === "fuse" ? "btn--warning active" : "btn--ghost"}`}
            onClick={() => setAction("fuse")}
            disabled={!isConnected}
          >
            🔥 Fuse
          </button>
        </div>
      </div>

      {/* Evolution */}
      <div className="control-group">
        <label className="control-group__label">Evolution</label>
        <div className="evolution-status">
          {canEvolve ? (
            <span className="evolution-ready">⚡ Ready to evolve!</span>
          ) : (
            <span className="evolution-countdown">
              Next: {formatCountdown(countdown)}
            </span>
          )}
        </div>
        <div className="btn-row">
          <button
            className="btn btn--accent"
            onClick={onEvolve}
            disabled={!isConnected || !canEvolve}
          >
            🧬 Evolve
          </button>
          <button
            className="btn btn--ghost btn--sm"
            onClick={onEvolveDev}
            disabled={!isConnected}
            title="Dev mode: skip time check"
          >
            ⚡ Dev
          </button>
        </div>
      </div>

      {/* Fusion */}
      {action === "fuse" && (
        <div className="control-group">
          <label className="control-group__label">Fusion</label>
          <p className="hint">
            Select two of your spores within distance 2 to fuse them.
          </p>
          <button
            className="btn btn--warning"
            onClick={onFuse}
            disabled={!canFuse}
          >
            🔥 Execute Fusion
          </button>
        </div>
      )}

      {/* Planting hint */}
      {action === "plant" && (
        <div className="control-group">
          <label className="control-group__label">Planting</label>
          <p className="hint">
            Click an empty cell to plant a spore.
            <br />
            Cost: <strong>0.0001 ETH</strong>
          </p>
        </div>
      )}

      {/* Transaction Status */}
      {txStatus !== "idle" && (
        <div className={`tx-status tx-status--${txStatus}`}>
          <div className="tx-status__header">
            {txStatus === "pending" && "⏳ Confirm in wallet…"}
            {txStatus === "confirming" && "⛏️ Confirming…"}
            {txStatus === "success" && "✅ Success!"}
            {txStatus === "error" && "❌ Error"}
          </div>
          {lastAction && (
            <div className="tx-status__action">{lastAction}</div>
          )}
          {txError && (
            <div className="tx-status__error">
              {txError.length > 120 ? txError.slice(0, 120) + "…" : txError}
            </div>
          )}
        </div>
      )}

      {!isConnected && (
        <div className="connect-prompt">
          Connect your wallet to play 🍄
        </div>
      )}
    </div>
  );
}
