import { ethers } from "hardhat";
import * as fs from "fs";
import * as path from "path";

async function main() {
  const [deployer] = await ethers.getSigners();
  const buildInfoDir = path.join(__dirname, "../artifacts/build-info");
  const statePath = path.join(__dirname, "../deployment-state.bscTestnet.json");
  const outDir = path.join(__dirname, "../verification");

  if (!fs.existsSync(outDir)) {
      fs.mkdirSync(outDir, { recursive: true });
  }

  // 1. Extract Standard JSON Input
  const buildFiles = fs.readdirSync(buildInfoDir);
  const latestBuildFile = buildFiles.filter(f => f.endsWith(".json"))[0];

  if (latestBuildFile) {
      console.log(`Extracting input from ${latestBuildFile}...`);
      const buildInfo = JSON.parse(fs.readFileSync(path.join(buildInfoDir, latestBuildFile), "utf8"));
      const input = buildInfo.input;

      const inputPath = path.join(outDir, "solc_input.json");
      fs.writeFileSync(inputPath, JSON.stringify(input, null, 2));
      console.log(`✅ Saved Standard JSON Input to ${inputPath}`);
  } else {
      console.error("❌ No build info found!");
  }

  // 2. Generate Constructor Arguments
  if (fs.existsSync(statePath)) {
      const state = JSON.parse(fs.readFileSync(statePath, "utf8"));
      const data = state.data;
      const args: Record<string, any> = {};

      // Diamond Args: Owner, DiamondCutFacet
      if (data.diamond && data.diamondCutFacet) {
          const abi = ["constructor(address _contractOwner, address _diamondCutFacet)"];
          const iface = new ethers.Interface(abi);
          const encoded = iface.encodeDeploy([deployer.address, data.diamondCutFacet]);
          args["Diamond"] = {
              address: data.diamond,
              constructorArguments: [deployer.address, data.diamondCutFacet],
              encodedArguments: encoded
          };
      }

      // Token (U) Args: name, symbol, decimals (assumed from deploy script)
       if (data.tokens && data.tokens.gameToken) {
          const abi = ["constructor(string name, string symbol, uint8 decimals)"];
          const iface = new ethers.Interface(abi);
           // NOTE: Values hardcoded based on deploy_test_token.ts
          const encoded = iface.encodeDeploy(["United Stables", "U", 18]);
          args["UnitedStables"] = {
              address: data.tokens.gameToken,
              constructorArguments: ["United Stables", "U", 18],
              encodedArguments: encoded
          };
      }

      // Vaults (Proxies) - No constructor args for implementation, but useful context

      const argsPath = path.join(outDir, "constructor_args.json");
      fs.writeFileSync(argsPath, JSON.stringify(args, null, 2));
      console.log(`✅ Saved Constructor Arguments to ${argsPath}`);
  } else {
       console.error("❌ State file not found!");
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
