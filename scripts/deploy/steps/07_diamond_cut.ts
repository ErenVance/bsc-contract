import hre, { ethers } from "hardhat";
import { loadConfig } from "../../config/index";
import { executeDiamondCut } from "../diamond-cut";
import { createFacetCuts } from "../facets";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
	id: "diamond_cut",
	name: "Execute Diamond Cut",
	run: async (state) => {
		const diamondAddress = state.get<string>("diamond");
		const diamondInitAddress = state.get<string>("diamondInit");
		const facetsMap = state.get<Record<string, string>>("facets");
		const vaults = state.get<{ gameVault: string; operationsVault: string }>("vaults");
		const tokens = state.get<{ gameToken: string; memeToken?: string } | undefined>("tokens");

		if (!diamondAddress || !diamondInitAddress || !facetsMap || !vaults) {
			throw new Error("Missing required addresses in state (diamond, init, facets, or vaults)");
		}

		const [deployer] = await ethers.getSigners();
		const deployerAddress = await deployer.getAddress();

		const facetDeployments = [];
		for (const [name, address] of Object.entries(facetsMap)) {
			const contract = await ethers.getContractAt(name, address);
			facetDeployments.push({ name, address, contract });
		}

		console.log("\n✂️  Creating facet cuts...");
		const cuts = await createFacetCuts(facetDeployments);

		console.log("\n📋 Loading configuration for init...");
		const config = loadConfig(hre.network.name, deployerAddress);

		if (tokens?.gameToken) {
			config.paymentToken = tokens.gameToken;
			console.log(`  💰 Payment Token (U): ${tokens.gameToken}`);
		}
		if (tokens?.memeToken) {
			config.memeToken = tokens.memeToken;
			console.log(`  🎭 Meme Token: ${tokens.memeToken}`);
		}
		config.gameVault = vaults.gameVault;
		config.operationsVault = vaults.operationsVault;

		const DiamondInit = await ethers.getContractFactory("DiamondInit");
		const initCalldata = DiamondInit.interface.encodeFunctionData("init", [config]);

		await executeDiamondCut(diamondAddress, cuts, diamondInitAddress, initCalldata, deployer);
	},
};
