import { ethers } from "hardhat";
import type { DeploymentStep } from "../runner";
import { deployVaults } from "../vault";

export const step: DeploymentStep = {
	id: "deploy_vaults",
	name: "Deploy Vaults",
	run: async (state) => {
		const diamondAddress = state.get<string>("diamond");
		if (!diamondAddress) {
			throw new Error("Diamond address not found in state");
		}

		console.log("\n🏦 Deploying Vaults...");
		const [deployer] = await ethers.getSigners();
		const deployerAddress = await deployer.getAddress();

		// Use shared deployVaults logic
		const vaults = await deployVaults(deployerAddress, diamondAddress, deployer);

		state.set("vaults", {
			gameVault: vaults.gameVaultAddress,
			operationsVault: vaults.operationsVaultAddress,
		});
	},
};
