import { ethers } from "hardhat";
import { deployFacets } from "../facets";
import type { DeploymentStep } from "../runner";

export const step: DeploymentStep = {
	id: "deploy_facets",
	name: "Deploy Facets",
	run: async (state) => {
		// Facet names from index.ts
		const facetNames = [
			"DiamondLoupeFacet",
			"OwnershipFacet",
			"PurchaseFacet",
			"RewardFacet",
			"AdminFacet",
			"LifecycleFacet",
			"ViewFacet",
			"ReinvestFacet",
			"ExitFacet",
			"CandyTapFacet",
			"FundraisingFacet",
			"OperationsFacet",
		];

		console.log(`\n📦 Deploying ${facetNames.length} facets...`);
		const [deployer] = await ethers.getSigners();

		// Use shared deploy logic
		const facets = await deployFacets(facetNames, deployer);

		// Save detailed results to state
		const facetsMap = Object.fromEntries(facets.map((f) => [f.name, f.address]));
		state.set("facets", facetsMap);
	},
};
