import type { BaseContract, Contract, Signer } from "ethers";
import { ethers } from "hardhat";
import { type FacetCut, FacetCutAction, getSelectors } from "../lib/diamond";

/**
 * Facet Deployment Result
 */
export interface FacetDeployment {
	name: string;
	address: string;
	contract: BaseContract;
}

/**
 * Batch deploy Facets
 * @param facetNames Array of Facet names
 * @param signer Signer
 * @returns Array of deployed Facet instances
 */
export async function deployFacets(facetNames: string[], signer?: Signer): Promise<FacetDeployment[]> {
	const facets: FacetDeployment[] = [];

	console.log(`\n📦 Deploying ${facetNames.length} facets...`);

	for (const facetName of facetNames) {
		console.log(`  Deploying ${facetName}...`);
		const Facet = await ethers.getContractFactory(facetName, signer);
		const facet = await Facet.deploy();
		await facet.waitForDeployment();
		const address = await facet.getAddress();
		console.log(`  ✅ ${facetName}: ${address}`);
		facets.push({
			name: facetName,
			address,
			contract: facet,
		});
	}

	console.log(`✅ All facets deployed\n`);
	return facets;
}

/**
 * Create FacetCut array from Facet deployment results
 * @param facets Array of Facet deployment results
 * @param action FacetCut action
 * @returns FacetCut array
 */
export async function createFacetCuts(
	facets: FacetDeployment[],
	action: FacetCutAction = FacetCutAction.Add,
): Promise<FacetCut[]> {
	const cuts: FacetCut[] = [];

	for (const facet of facets) {
		const selectors = getSelectors(facet.contract as Contract);

		cuts.push({
			facetAddress: facet.address,
			action,
			functionSelectors: selectors,
		});

		console.log(`  ${facet.name}: ${selectors.length} functions`);
	}

	return cuts;
}

/**
 * Create FacetCut array from Contract array (backward compatible)
 * @param contracts Array of Contract instances
 * @param facetNames Array of Facet names (for logging)
 * @param action FacetCut action
 * @returns FacetCut array
 */
export async function createFacetCutsFromContracts(
	contracts: Contract[],
	facetNames: string[],
	action: FacetCutAction = FacetCutAction.Add,
): Promise<FacetCut[]> {
	const cuts: FacetCut[] = [];

	for (let i = 0; i < contracts.length; i++) {
		const contract = contracts[i];
		const facetName = facetNames[i];
		const selectors = getSelectors(contract);

		cuts.push({
			facetAddress: await contract.getAddress(),
			action,
			functionSelectors: selectors,
		});

		console.log(`  ${facetName}: ${selectors.length} functions`);
	}

	return cuts;
}
