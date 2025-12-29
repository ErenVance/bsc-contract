import { ethers } from "hardhat";
import * as fs from "fs";
import * as path from "path";

async function main() {
  const [deployer] = await ethers.getSigners();
  const statePath = path.join(__dirname, "../deployment-state.bscTestnet.json");

  if (!fs.existsSync(statePath)) {
      console.error("State file not found");
      process.exit(1);
  }

  const state = JSON.parse(fs.readFileSync(statePath, "utf8"));
  const data = state.data;

  let script = "#!/bin/bash\n\n";
  script += "# Verification Script for BSC Testnet\n";
  script += "# Generated automatically\n\n";

  // Token (United Stables)
  if (data.tokens && data.tokens.gameToken) {
    script += `# United Stables (U)\n`;
    // Note: Arguments based on deploy_test_token.ts modifications
    script += `npx hardhat verify --network bscTestnet ${data.tokens.gameToken} "United Stables" "U" 18\n\n`;
  }

  // DiamondCutFacet
  if (data.diamondCutFacet) {
    script += `# DiamondCutFacet\n`;
    script += `npx hardhat verify --network bscTestnet ${data.diamondCutFacet}\n\n`;
  }

  // Diamond
  if (data.diamond) {
    script += `# Diamond\n`;
    script += `# Args: Owner, DiamondCutFacet\n`;
    script += `npx hardhat verify --network bscTestnet ${data.diamond} "${deployer.address}" "${data.diamondCutFacet}"\n\n`;
  }

  // DiamondInit
  if (data.diamondInit) {
    script += `# DiamondInit\n`;
    script += `npx hardhat verify --network bscTestnet ${data.diamondInit}\n\n`;
  }

  // Vaults
  if (data.vaults) {
    script += `# Vaults (Proxy Verification)\n`;
    if (data.vaults.gameVault) {
        script += `npx hardhat verify --network bscTestnet ${data.vaults.gameVault}\n`;
    }
    if (data.vaults.operationsVault) {
        script += `npx hardhat verify --network bscTestnet ${data.vaults.operationsVault}\n`;
    }
    script += "\n";
  }

  // Facets
  if (data.facets) {
    script += `# Facets\n`;
    for (const [name, address] of Object.entries(data.facets)) {
        script += `npx hardhat verify --network bscTestnet ${address} # ${name}\n`;
    }
  }

  fs.writeFileSync("verify_contracts.sh", script);
  console.log("Generated verify_contracts.sh");
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
