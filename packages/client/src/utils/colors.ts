/**
 * Derive colors from a pattern hash (mirrors RenderSystem._hashToColor)
 */

export function hashToColor(hash: string, offset: number): string {
  const hexChars = "0123456789ABCDEF";
  const bytes = hash.replace("0x", "");
  let color = "#";

  for (let i = 0; i < 6; i++) {
    const byteIndex = ((offset + Math.floor(i / 2)) % 32) * 2;
    const byte = parseInt(bytes.slice(byteIndex, byteIndex + 2), 16);

    if (i % 2 === 0) {
      color += hexChars[byte >> 4];
    } else {
      color += hexChars[byte & 0x0f];
    }
  }

  return color;
}

/**
 * Get complexity level from spore data
 */
export function getComplexity(
  generation: number,
  fusionCount: number
): number {
  return generation + fusionCount * 2;
}

/**
 * Get complexity label
 */
export function getComplexityLabel(complexity: number): string {
  if (complexity < 5) return "Simple";
  if (complexity <= 15) return "Geometric";
  return "Complex";
}

/**
 * Get a CSS-friendly color for grid rendering based on hash
 */
export function getSporeColor(patternHash: string): string {
  return hashToColor(patternHash, 4);
}

/**
 * Get glow color for a spore
 */
export function getSporeGlowColor(patternHash: string): string {
  return hashToColor(patternHash, 10);
}

/**
 * Complexity-based opacity
 */
export function getSporeOpacity(complexity: number): number {
  if (complexity < 5) return 0.7;
  if (complexity <= 15) return 0.85;
  return 1.0;
}

/**
 * Convert hex color to rgba
 */
export function hexToRgba(hex: string, alpha: number): string {
  const r = parseInt(hex.slice(1, 3), 16);
  const g = parseInt(hex.slice(3, 5), 16);
  const b = parseInt(hex.slice(5, 7), 16);
  return `rgba(${r}, ${g}, ${b}, ${alpha})`;
}
