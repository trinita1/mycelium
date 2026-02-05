import { useCallback, useEffect, useRef, useState } from "react";
import { GRID_WIDTH, GRID_HEIGHT } from "../config/contracts";
import type { GridSpore, GameAction } from "../types";
import {
  getSporeColor,
  getSporeGlowColor,
  getComplexity,
  hexToRgba,
} from "../utils/colors";

interface GridCanvasProps {
  spores: Map<string, GridSpore>;
  selectedSporeId: bigint | null;
  fusionTarget: bigint | null;
  action: GameAction;
  onCellClick: (x: number, y: number) => void;
  onSporeClick: (tokenId: bigint, x: number, y: number) => void;
}

const CELL_SIZE = 32;
const GAP = 1;
const CANVAS_W = GRID_WIDTH * (CELL_SIZE + GAP) + GAP;
const CANVAS_H = GRID_HEIGHT * (CELL_SIZE + GAP) + GAP;

export function GridCanvas({
  spores,
  selectedSporeId,
  fusionTarget,
  action,
  onCellClick,
  onSporeClick,
}: GridCanvasProps) {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const [hoverCell, setHoverCell] = useState<{ x: number; y: number } | null>(
    null
  );
  const animFrameRef = useRef<number>(0);

  // ── Coordinate helpers ────────────────────────────────
  const cellFromPixel = useCallback(
    (px: number, py: number): { x: number; y: number } | null => {
      const x = Math.floor(px / (CELL_SIZE + GAP));
      const y = Math.floor(py / (CELL_SIZE + GAP));
      if (x < 0 || x >= GRID_WIDTH || y < 0 || y >= GRID_HEIGHT) return null;
      return { x, y };
    },
    []
  );

  const cellTopLeft = (cx: number, cy: number) => ({
    px: cx * (CELL_SIZE + GAP) + GAP,
    py: cy * (CELL_SIZE + GAP) + GAP,
  });

  // ── Draw ──────────────────────────────────────────────
  const draw = useCallback(
    (time: number) => {
      const canvas = canvasRef.current;
      if (!canvas) return;
      const ctx = canvas.getContext("2d");
      if (!ctx) return;

      // Background
      ctx.fillStyle = "#0a0a0f";
      ctx.fillRect(0, 0, CANVAS_W, CANVAS_H);

      // Grid lines / empty cells
      for (let x = 0; x < GRID_WIDTH; x++) {
        for (let y = 0; y < GRID_HEIGHT; y++) {
          const { px, py } = cellTopLeft(x, y);
          const key = `${x},${y}`;
          const spore = spores.get(key);

          if (spore && spore.data.isAlive) {
            drawSpore(ctx, px, py, spore, time);
          } else {
            // Empty cell
            ctx.fillStyle = "#111118";
            ctx.fillRect(px, py, CELL_SIZE, CELL_SIZE);
          }
        }
      }

      // Hover highlight
      if (hoverCell) {
        const { px, py } = cellTopLeft(hoverCell.x, hoverCell.y);
        const key = `${hoverCell.x},${hoverCell.y}`;
        const hasSpore = spores.has(key);

        ctx.strokeStyle =
          action === "plant" && !hasSpore
            ? "#22c55e"
            : action === "fuse" && hasSpore
              ? "#f59e0b"
              : "#7c3aed";
        ctx.lineWidth = 2;
        ctx.strokeRect(px - 1, py - 1, CELL_SIZE + 2, CELL_SIZE + 2);
      }

      // Selection highlight
      if (selectedSporeId !== null) {
        highlightSpore(ctx, selectedSporeId, "#7c3aed", time);
      }
      if (fusionTarget !== null) {
        highlightSpore(ctx, fusionTarget, "#f59e0b", time);
      }

      animFrameRef.current = requestAnimationFrame(draw);
    },
    [spores, hoverCell, selectedSporeId, fusionTarget, action]
  );

  function drawSpore(
    ctx: CanvasRenderingContext2D,
    px: number,
    py: number,
    spore: GridSpore,
    time: number
  ) {
    const hash = spore.data.patternHash;
    const color = getSporeColor(hash);
    const glowColor = getSporeGlowColor(hash);
    const complexity = getComplexity(
      Number(spore.data.generation),
      Number(spore.data.fusionCount)
    );
    const cx = px + CELL_SIZE / 2;
    const cy = py + CELL_SIZE / 2;

    // Glow pulse
    const pulse = 0.6 + 0.4 * Math.sin(time * 0.002 + Number(spore.tokenId));
    const glowRadius = (CELL_SIZE / 2) * 1.2;

    const gradient = ctx.createRadialGradient(
      cx,
      cy,
      0,
      cx,
      cy,
      glowRadius
    );
    gradient.addColorStop(0, hexToRgba(glowColor, 0.4 * pulse));
    gradient.addColorStop(1, "transparent");
    ctx.fillStyle = gradient;
    ctx.fillRect(px - 4, py - 4, CELL_SIZE + 8, CELL_SIZE + 8);

    // Body
    if (complexity < 5) {
      // Simple: single circle
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.35, 0, Math.PI * 2);
      ctx.fillStyle = color;
      ctx.fill();
      // Core
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.12, 0, Math.PI * 2);
      ctx.fillStyle = "rgba(255,255,255,0.4)";
      ctx.fill();
    } else if (complexity <= 15) {
      // Geometric: ring + inner
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.4, 0, Math.PI * 2);
      ctx.strokeStyle = color;
      ctx.lineWidth = 2;
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.22, 0, Math.PI * 2);
      ctx.fillStyle = color;
      ctx.fill();
      // Radial ticks
      const ticks = 4 + (Number(spore.data.fusionCount) % 4);
      for (let i = 0; i < ticks; i++) {
        const angle = (i / ticks) * Math.PI * 2;
        const r1 = CELL_SIZE * 0.22;
        const r2 = CELL_SIZE * 0.4;
        ctx.beginPath();
        ctx.moveTo(cx + Math.cos(angle) * r1, cy + Math.sin(angle) * r1);
        ctx.lineTo(cx + Math.cos(angle) * r2, cy + Math.sin(angle) * r2);
        ctx.strokeStyle = hexToRgba(color, 0.5);
        ctx.lineWidth = 1;
        ctx.stroke();
      }
    } else {
      // Complex: mycelium branches
      const branches = 5 + (Number(spore.data.generation) % 4);
      const seed = parseInt(hash.slice(2, 10), 16);
      for (let i = 0; i < branches; i++) {
        const angle =
          (i / branches) * Math.PI * 2 + ((seed % 30) * Math.PI) / 180;
        const len = CELL_SIZE * 0.4;
        ctx.beginPath();
        ctx.moveTo(cx, cy);
        const cp1x = cx + Math.cos(angle + 0.3) * len * 0.5;
        const cp1y = cy + Math.sin(angle + 0.3) * len * 0.5;
        const ex = cx + Math.cos(angle) * len;
        const ey = cy + Math.sin(angle) * len;
        ctx.quadraticCurveTo(cp1x, cp1y, ex, ey);
        ctx.strokeStyle = color;
        ctx.lineWidth = 2;
        ctx.stroke();
        // Node
        ctx.beginPath();
        ctx.arc(ex, ey, 2, 0, Math.PI * 2);
        ctx.fillStyle = glowColor;
        ctx.fill();
      }
      // Center
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.15, 0, Math.PI * 2);
      ctx.fillStyle = color;
      ctx.fill();
      ctx.beginPath();
      ctx.arc(cx, cy, CELL_SIZE * 0.06, 0, Math.PI * 2);
      ctx.fillStyle = "rgba(255,255,255,0.6)";
      ctx.fill();
    }
  }

  function highlightSpore(
    ctx: CanvasRenderingContext2D,
    tokenId: bigint,
    color: string,
    time: number
  ) {
    for (const [key, spore] of spores) {
      if (spore.tokenId === tokenId) {
        const [sx, sy] = key.split(",").map(Number);
        const { px, py } = cellTopLeft(sx, sy);
        const pulse = 0.5 + 0.5 * Math.sin(time * 0.005);
        ctx.strokeStyle = hexToRgba(color, 0.6 + 0.4 * pulse);
        ctx.lineWidth = 3;
        ctx.strokeRect(px - 2, py - 2, CELL_SIZE + 4, CELL_SIZE + 4);
        break;
      }
    }
  }

  // ── Animation loop ────────────────────────────────────
  useEffect(() => {
    animFrameRef.current = requestAnimationFrame(draw);
    return () => cancelAnimationFrame(animFrameRef.current);
  }, [draw]);

  // ── Mouse events ──────────────────────────────────────
  const handleMouseMove = useCallback(
    (e: React.MouseEvent<HTMLCanvasElement>) => {
      const rect = canvasRef.current?.getBoundingClientRect();
      if (!rect) return;
      const cell = cellFromPixel(e.clientX - rect.left, e.clientY - rect.top);
      setHoverCell(cell);
    },
    [cellFromPixel]
  );

  const handleClick = useCallback(
    (e: React.MouseEvent<HTMLCanvasElement>) => {
      const rect = canvasRef.current?.getBoundingClientRect();
      if (!rect) return;
      const cell = cellFromPixel(e.clientX - rect.left, e.clientY - rect.top);
      if (!cell) return;

      const key = `${cell.x},${cell.y}`;
      const spore = spores.get(key);

      if (spore && spore.data.isAlive) {
        onSporeClick(spore.tokenId, cell.x, cell.y);
      } else {
        onCellClick(cell.x, cell.y);
      }
    },
    [cellFromPixel, spores, onCellClick, onSporeClick]
  );

  const handleMouseLeave = useCallback(() => setHoverCell(null), []);

  return (
    <div className="grid-canvas-wrapper">
      <canvas
        ref={canvasRef}
        width={CANVAS_W}
        height={CANVAS_H}
        onClick={handleClick}
        onMouseMove={handleMouseMove}
        onMouseLeave={handleMouseLeave}
        style={{ cursor: action === "plant" ? "crosshair" : "pointer" }}
      />
      <div className="grid-coords">
        {hoverCell ? `(${hoverCell.x}, ${hoverCell.y})` : "—"}
      </div>
    </div>
  );
}
