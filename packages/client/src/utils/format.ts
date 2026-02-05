import { formatEther } from "viem";

/**
 * Shorten an address: 0x1234...5678
 */
export function shortenAddress(address: string): string {
  if (!address) return "";
  return `${address.slice(0, 6)}…${address.slice(-4)}`;
}

/**
 * Format wei to ETH with fixed decimals
 */
export function formatETH(wei: bigint, decimals = 4): string {
  return parseFloat(formatEther(wei)).toFixed(decimals);
}

/**
 * Format a timestamp to relative time
 */
export function timeAgo(timestamp: number): string {
  const now = Math.floor(Date.now() / 1000);
  const diff = now - timestamp;

  if (diff < 60) return `${diff}s ago`;
  if (diff < 3600) return `${Math.floor(diff / 60)}m ago`;
  if (diff < 86400) return `${Math.floor(diff / 3600)}h ago`;
  return `${Math.floor(diff / 86400)}d ago`;
}

/**
 * Format countdown until next evolution
 */
export function formatCountdown(secondsRemaining: number): string {
  if (secondsRemaining <= 0) return "Ready!";
  const m = Math.floor(secondsRemaining / 60);
  const s = secondsRemaining % 60;
  return `${m}:${s.toString().padStart(2, "0")}`;
}
