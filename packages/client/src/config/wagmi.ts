import { getDefaultConfig } from "@rainbow-me/rainbowkit";
import { baseSepolia } from "wagmi/chains";

const projectId =
  import.meta.env.VITE_WALLETCONNECT_PROJECT_ID ?? "mycelium-dev-local";

export const wagmiConfig = getDefaultConfig({
  appName: "Mycelium",
  projectId,
  chains: [baseSepolia],
  ssr: false,
});
