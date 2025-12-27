import { ethers } from "hardhat";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
	id: "deploy_diamond",
	name: "Deploy Diamond",
	run: async (state) => {
		const diamondCutFacetAddress = state.get<string>("diamondCutFacet");
		if (!diamondCutFacetAddress) {
			throw new Error("DiamondCutFacet address not found in state");
		}

		console.log("\n💎 Deploying Diamond...");
		const [deployer] = await ethers.getSigners();
		const deployerAddress = await deployer.getAddress();

		const Diamond = await ethers.getContractFactory("Diamond", deployer);
		const diamond = await Diamond.deploy(deployerAddress, diamondCutFacetAddress);
		await diamond.waitForDeployment();

		const diamondAddress = await diamond.getAddress();
		console.log(`✅ Diamond: ${diamondAddress}`);

		state.set("diamond", diamondAddress);
	},
};
