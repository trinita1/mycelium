import { useSporeSVG } from "../hooks/useSporeSVG";
import type { SporeData } from "../types";
import { getComplexity, getComplexityLabel, getSporeColor } from "../utils/colors";
import { shortenAddress, timeAgo } from "../utils/format";

interface SporeCardProps {
  tokenId: bigint;
  data: SporeData;
  isSelected?: boolean;
  isFusionTarget?: boolean;
  onSelect?: () => void;
  onFuseWith?: () => void;
}

export function SporeCard({
  tokenId,
  data,
  isSelected,
  isFusionTarget,
  onSelect,
  onFuseWith,
}: SporeCardProps) {
  const { svg, loading: svgLoading } = useSporeSVG(tokenId);
  const complexity = getComplexity(
    Number(data.generation),
    Number(data.fusionCount)
  );
  const level = getComplexityLabel(complexity);
  const color = getSporeColor(data.patternHash);

  return (
    <div
      className={`spore-card ${isSelected ? "selected" : ""} ${isFusionTarget ? "fusion-target" : ""}`}
      style={{ borderColor: isSelected ? color : undefined }}
    >
      {/* SVG Preview */}
      <div className="spore-card__preview">
        {svgLoading ? (
          <div className="spore-card__loading">
            <div className="spinner" />
          </div>
        ) : svg ? (
          <div
            className="spore-card__svg"
            dangerouslySetInnerHTML={{ __html: svg }}
          />
        ) : (
          <div className="spore-card__placeholder">
            <span style={{ color }}>●</span>
          </div>
        )}
      </div>

      {/* Info */}
      <div className="spore-card__info">
        <h3 className="spore-card__title">
          Spore #{tokenId.toString()}
          {!data.isAlive && <span className="tag tag--dead">DEAD</span>}
        </h3>

        <div className="spore-card__stats">
          <div className="stat">
            <span className="stat__label">Generation</span>
            <span className="stat__value">{data.generation.toString()}</span>
          </div>
          <div className="stat">
            <span className="stat__label">Fusions</span>
            <span className="stat__value">{data.fusionCount.toString()}</span>
          </div>
          <div className="stat">
            <span className="stat__label">Complexity</span>
            <span className="stat__value">
              {complexity} <small>({level})</small>
            </span>
          </div>
          <div className="stat">
            <span className="stat__label">Position</span>
            <span className="stat__value">
              ({data.x.toString()}, {data.y.toString()})
            </span>
          </div>
          <div className="stat">
            <span className="stat__label">Owner</span>
            <span className="stat__value mono">
              {data.owner === "0x0000000000000000000000000000000000000000"
                ? "Wild 🌿"
                : shortenAddress(data.owner)}
            </span>
          </div>
        </div>

        {/* Actions */}
        <div className="spore-card__actions">
          {onSelect && !isSelected && (
            <button className="btn btn--sm btn--primary" onClick={onSelect}>
              Select
            </button>
          )}
          {onFuseWith && isSelected && (
            <button className="btn btn--sm btn--warning" onClick={onFuseWith}>
              Fuse Target
            </button>
          )}
          {isFusionTarget && (
            <span className="tag tag--fusion">🔥 Fusion Target</span>
          )}
        </div>
      </div>
    </div>
  );
}
