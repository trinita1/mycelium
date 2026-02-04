# Mycelium - Technical Specification (Testnet Edition)
## Simplified for Base Sepolia Development

**Version**: 1.1 - Testnet  
**Target**: Base Sepolia  
**Framework**: MUD v2 (Lattice)  
**Date**: 2026-02-04

---

## ⚡ Changements pour Testnet (vs Mainnet)

| Feature | Mainnet | Testnet (Sepolia) |
|---------|---------|-------------------|
| **Evolution** | Chainlink Keepers ($10/mois) | Fonction `evolve()` publique + check temps |
| **Trésorerie** | Gnosis Safe (multi-sig 2/3) | EOA simple (wallet standard) |
| **LINK** | Acheté | Faucet gratuit |

---

## 1. Architecture Simplifiée Testnet

```
┌─────────────────────────────────────────────────────────────────┐
│                        MYCELIUM WORLD                           │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │   Spore      │  │   Grid       │  │   Evolution          │  │
│  │   (ERC721)   │  │   (MUD Store)│  │   (Time-gated)       │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐                             │
│  │   SVG        │  │   Treasury   │                             │
│  │   Renderer   │  │   (EOA)      │                             │
│  │   (On-Chain) │  │   Simple     │                             │
│  └──────────────┘  └──────────────┘                             │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Evolution sans Chainlink (Testnet)

### 2.1 Time-Gated Evolution

```solidity
contract EvolutionSystem is System {
    uint256 public constant GRID_WIDTH = 20;
    uint256 public constant GRID_HEIGHT = 20;
    uint256 public constant EVOLUTION_INTERVAL = 1 hours; // ou 5 min pour tests
    
    uint256 public lastEvolutionTime;
    
    // SUR TESTNET: Fonction publique avec check temps
    function evolve() external {
        require(
            block.timestamp >= lastEvolutionTime + EVOLUTION_INTERVAL,
            "Too early"
        );
        
        lastEvolutionTime = block.timestamp;
        
        // Logique Conway's Game of Life
        _runEvolutionCycle();
        
        emit GlobalEvolution(block.number, block.timestamp);
    }
    
    // Pour tests rapides - DEV ONLY
    function evolveDev() external onlyOwner {
        _runEvolutionCycle();
    }
    
    function _runEvolutionCycle() internal {
        // ... logique d'evolution
    }
}
```

### 2.2 Option: Chainlink Keepers sur Testnet (Gratuit)

Si vous voulez quand même tester Keepers:

```solidity
// Même code que mainnet, mais LINK gratuit via faucet
contract MyceliumKeeper is AutomationCompatibleInterface {
    // ... keeper code
}
```

**Faucet LINK Base Sepolia:**
1. Allez sur https://faucets.chain.link/base-sepolia
2. Connectez votre wallet
3. Demandez 20 LINK (gratuit)
4. Fondez le contrat Keeper

---

## 3. Trésorerie Simplifiée (Testnet)

### 3.1 EOA au lieu de Gnosis Safe

```solidity
contract SporeNFT is ERC721, Ownable {
    
    // SUR TESTNET: Simple adresse EOA
    address public treasury;
    
    constructor(address _treasury) {
        treasury = _treasury; // Votre wallet de test
    }
    
    function _distributeMintFee(uint256 amount) internal {
        // 2% créateur
        uint256 creatorShare = (amount * 200) / 10000;
        // 1% évolution
        uint256 evolutionShare = (amount * 100) / 10000;
        // 97% trésorerie
        uint256 treasuryShare = amount - creatorShare - evolutionShare;
        
        (bool success1, ) = owner().call{value: creatorShare}("");
        require(success1, "Creator transfer failed");
        
        (bool success2, ) = evolutionPool.call{value: evolutionShare}("");
        require(success2, "Evolution transfer failed");
        
        // Directement vers EOA (pas de multi-sig sur testnet)
        (bool success3, ) = treasury.call{value: treasuryShare}("");
        require(success3, "Treasury transfer failed");
    }
}
```

### 3.2 Pourquoi c'est OK sur Testnet

- **Pas de vrais fonds** = Pas de risque de hack
- **Tests rapides** = Pas besoin de 3 signatures
- **Simple à débugger** = Une seule clé à gérer

---

## 4. MUD Configuration (inchangée)

```typescript
// mud.config.ts - MÊME CONFIG
export default mudConfig({
  namespace: "mycelium",
  tables: {
    Spore: {
      schema: {
        owner: "address",
        birthBlock: "uint256",
        generation: "uint256",
        x: "uint256",
        y: "uint256",
        patternHash: "bytes32",
        fusionCount: "uint256",
        isAlive: "bool",
      },
      keySchema: {
        tokenId: "uint256",
      },
    },
    Grid: {
      schema: {
        sporeId: "uint256",
        lastUpdated: "uint256",
      },
      keySchema: {
        x: "uint256",
        y: "uint256",
      },
    },
  },
  systems: {
    PlantSystem: { name: "PlantSystem", openAccess: true },
    EvolveSystem: { name: "EvolveSystem", openAccess: true }, // CHANGÉ: true pour testnet
    FusionSystem: { name: "FusionSystem", openAccess: true },
  },
});
```

---

## 5. SVG On-Chain (inchangé)

Le renderer SVG fonctionne identiquement sur testnet et mainnet.

```solidity
function tokenURI(uint256 tokenId) public view override returns (string memory) {
    require(_exists(tokenId), "Token does not exist");
    return _generateSVG(tokenId); // MÊME CODE
}
```

---

## 6. Tests Foundry (inchangés)

Tous les tests restent valables:

```solidity
function test_EvolutionCycle() public {
    // Plant 3 spores en ligne
    sporeNFT.plant{value: 0.0001 ether}(5, 5);
    sporeNFT.plant{value: 0.0001 ether}(5, 6);
    sporeNFT.plant{value: 0.0001 ether}(5, 7);
    
    // Avance le temps (Foundry cheat)
    vm.warp(block.timestamp + 1 hours);
    
    // Appelle evolve() directement (pas besoin de Keeper sur testnet)
    evolution.evolve();
    
    // Vérifie les births
    assertTrue(evolution.grid(4, 6) > 0);
    assertTrue(evolution.grid(6, 6) > 0);
}
```

---

## 7. Déploiement Testnet

### 7.1 Ordre de déploiement

```bash
# 1. Setup MUD
pnpm create mud@latest mycelium --template vanilla
cd mycelium

# 2. Déployer tables et systems
pnpm mud deploy --profile base-sepolia

# 3. Déployer SporeNFT (avec votre EOA comme treasury)
forge create SporeNFT \
  --constructor-args YOUR_WALLET_ADDRESS \
  --rpc-url https://sepolia.base.org \
  --private-key $PRIVATE_KEY

# 4. Déployer EvolutionSystem (avec check temps)
forge create EvolutionSystem \
  --constructor-args SPORE_NFT_ADDRESS \
  --rpc-url https://sepolia.base.org \
  --private-key $PRIVATE_KEY

# 5. (Optionnel) Déployer Keeper si vous voulez tester Chainlink
forge create MyceliumKeeper \
  --constructor-args EVOLUTION_ADDRESS \
  --rpc-url https://sepolia.base.org \
  --private-key $PRIVATE_KEY
```

### 7.2 Faucet Base Sepolia ETH

```bash
# Obtenir du ETH gratuit pour gas
curl -X POST https://sepolia.base.org/faucet \
  -d "{\"address\":\"YOUR_ADDRESS\"}"
```

---

## 8. Coûts Testnet

| Item | Coût |
|------|------|
| Deployment | $0 (faucet ETH) |
| Gas | $0 (faucet ETH) |
| LINK (optionnel) | $0 (faucet LINK) |
| **Total** | **$0** |

---

## 9. Migration Mainnet (quand ready)

Quand vous serez prêt pour mainnet:

```solidity
// 1. Changer EvolveSystem
function evolve() external onlyKeeper { // Ajouter onlyKeeper
    // ... même logique
}

// 2. Changer treasury
address public treasury; // → Gnosis Safe

// 3. Déployer Keeper avec LINK réel
// 4. Setup Gnosis Safe 2/3
```

---

## 10. Résumé des Changements

| Composant | Testnet | Mainnet (futur) |
|-----------|---------|-----------------|
| Evolution | `evolve()` public + time check | `onlyKeeper` modifier |
| Trésorerie | EOA simple | Gnosis Safe 2/3 |
| Keeper | Optionnel (faucet) | Requis ($10/mois) |
| Accès Systems | `openAccess: true` | `EvolveSystem: false` |

---

**Ce document remplace la section "Testnet" des specs originales. Le reste (SVG, ECS, économie) reste identique.**
