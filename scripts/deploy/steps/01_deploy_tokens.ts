import hre, { ethers } from "hardhat";
import { loadNetworkConfig } from "../../config/index";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
	id: "setup_tokens",
	name: "Setup Token Addresses",
	run: async (state) => {
		const networkConfig = loadNetworkConfig(hre.network.name);

		if (networkConfig.gameToken) {
			console.log("📦 Using existing U token...");
			console.log(`  ✅ U: ${networkConfig.gameToken}`);

			state.set("tokens", {
				gameToken: networkConfig.gameToken,
			});
			console.log("✅ Token addresses saved to state\n");
		} else if (hre.network.name === "localhost" || hre.network.name === "hardhat") {
			// Deploy mock token for local development
			console.log("📦 Deploying MockERC20 for local development...");
			const [deployer] = await ethers.getSigners();

			const MockERC20 = await ethers.getContractFactory("MockERC20", deployer);
			const mockToken = await MockERC20.deploy("Mock USD", "mUSD", 18);
			await mockToken.waitForDeployment();
			const mockTokenAddress = await mockToken.getAddress();

			console.log(`  ✅ MockERC20 (mUSD): ${mockTokenAddress}`);

			// Mint some tokens to deployer for testing
			const mintAmount = ethers.parseEther("1000000"); // 1M tokens
			await mockToken.mint(await deployer.getAddress(), mintAmount);
			console.log(`  ✅ Minted 1,000,000 mUSD to deployer`);

			state.set("tokens", {
				gameToken: mockTokenAddress,
			});
			console.log("✅ Mock token deployed and saved to state\n");
		} else {
			throw new Error(
				`No gameToken configured for network ${hre.network.name}. ` +
				"Please set 'gameToken' in the network config file."
			);
		}
	},
};
