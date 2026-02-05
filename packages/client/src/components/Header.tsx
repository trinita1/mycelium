import { WalletConnect } from "./WalletConnect";

interface HeaderProps {
  totalSpores: number;
  aliveSpores: number;
}

export function Header({ totalSpores, aliveSpores }: HeaderProps) {
  return (
    <header className="header">
      <div className="header__brand">
        <h1 className="header__title">
          <span className="header__icon">🍄</span>
          Mycelium
        </h1>
        <span className="header__subtitle">On-Chain Cellular Automaton</span>
      </div>

      <div className="header__stats">
        <div className="header__stat">
          <span className="header__stat-value">{aliveSpores}</span>
          <span className="header__stat-label">Alive</span>
        </div>
        <div className="header__stat">
          <span className="header__stat-value">{totalSpores}</span>
          <span className="header__stat-label">Total</span>
        </div>
      </div>

      <WalletConnect />
    </header>
  );
}
