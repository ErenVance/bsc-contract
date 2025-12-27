import { ethers } from "hardhat";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
  id: "deploy_diamond_cut_facet",
  name: "Deploy DiamondCutFacet",
  run: async (state) => {
    console.log("\n📦 Deploying DiamondCutFacet...");
    const [deployer] = await ethers.getSigners();

    const DiamondCutFacet = await ethers.getContractFactory("DiamondCutFacet", deployer);
    const diamondCutFacet = await DiamondCutFacet.deploy();
    await diamondCutFacet.waitForDeployment();

    const address = await diamondCutFacet.getAddress();
    console.log(`✅ DiamondCutFacet: ${address}`);

    state.set("diamondCutFacet", address);
  },
};
