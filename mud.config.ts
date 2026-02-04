import { mudConfig, resolveTableId } from "@latticexyz/world/register";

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
    Config: {
      schema: {
        gridWidth: "uint256",
        gridHeight: "uint256",
        evolutionInterval: "uint256",
        mintFee: "uint256",
        paused: "bool",
      },
      keySchema: {},
    },
  },
  systems: {
    PlantSystem: {
      name: "PlantSystem",
      openAccess: true,
    },
    EvolveSystem: {
      name: "EvolveSystem",
      openAccess: true,
    },
    FusionSystem: {
      name: "FusionSystem",
      openAccess: true,
    },
  },
});
