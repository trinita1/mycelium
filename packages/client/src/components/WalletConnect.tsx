import { ConnectButton } from "@rainbow-me/rainbowkit";

export function WalletConnect() {
  return (
    <div className="wallet-connect">
      <ConnectButton
        chainStatus="icon"
        accountStatus="address"
        showBalance={true}
      />
    </div>
  );
}
