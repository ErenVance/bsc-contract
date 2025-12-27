import { ethers } from "hardhat";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
  id: "deploy_init",
  name: "Deploy DiamondInit",
  run: async (state) => {
    console.log("📦 Deploying DiamondInit...");
    const [deployer] = await ethers.getSigners();

    const DiamondInit = await ethers.getContractFactory("DiamondInit", deployer);
    const diamondInit = await DiamondInit.deploy();
    await diamondInit.waitForDeployment();

    const address = await diamondInit.getAddress();
    console.log(`✅ DiamondInit: ${address}`);

    state.set("diamondInit", address);
  },
};
