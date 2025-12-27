import type { Contract } from "ethers";
import hre, { ethers } from "hardhat";
import { type FacetCut, FacetCutAction, getSelectors } from "../lib/diamond";

/**
 * Diamond Upgrade Script Template
 * Reference: https://github.com/mudgen/diamond-3-hardhat
 *
 * Usage:
 * 1. Set DIAMOND_ADDRESS environment variable
 * 2. Configure facets to upgrade in the main() function
 * 3. Run: npx hardhat run scripts/upgrade/index.ts --network <network>
 */

// ========================================
// Configuration Section
// ========================================
const DIAMOND_ADDRESS = process.env.DIAMOND_ADDRESS || "";

async function main(): Promise<void> {
	if (!DIAMOND_ADDRESS) {
		throw new Error("Please set DIAMOND_ADDRESS environment variable");
	}

	const [deployer] = await ethers.getSigners();
	const deployerAddress = await deployer.getAddress();

	console.log(`\n${"=".repeat(60)}`);
	console.log("💎 DIAMOND UPGRADE");
	console.log("=".repeat(60));
	console.log(`Network: ${hre.network.name}`);
	console.log(`Deployer: ${deployerAddress}`);
	console.log(`Diamond: ${DIAMOND_ADDRESS}`);
	console.log("=".repeat(60));

	// ========================================
	// Upgrade Helper Functions
	// ========================================

	/**
	 * Add new Facet
	 */
	async function _addFacet(facetName: string): Promise<FacetCut> {
		console.log(`\n📦 Deploying new facet: ${facetName}...`);
		const Facet = await ethers.getContractFactory(facetName, deployer);
		const facet = await Facet.deploy();
		await facet.waitForDeployment();
		const facetAddress = await facet.getAddress();
		console.log(`✅ ${facetName}: ${facetAddress}`);

		return {
			facetAddress,
			action: FacetCutAction.Add,
			functionSelectors: getSelectors(facet as Contract),
		};
	}

	/**
	 * Replace existing Facet
	 */
	async function replaceFacet(facetName: string): Promise<FacetCut> {
		console.log(`\n🔄 Deploying replacement facet: ${facetName}...`);
		const Facet = await ethers.getContractFactory(facetName, deployer);
		const facet = await Facet.deploy();
		await facet.waitForDeployment();
		const facetAddress = await facet.getAddress();
		console.log(`✅ ${facetName}: ${facetAddress}`);

		return {
			facetAddress,
			action: FacetCutAction.Replace,
			functionSelectors: getSelectors(facet as Contract),
		};
	}

	/**
	 * Remove specific functions from Facet
	 */
	function _removeFunctions(functionSignatures: string[]): FacetCut {
		console.log(`\n🗑️  Removing functions...`);
		const iface = new ethers.Interface(functionSignatures.map((v) => `function ${v}`));
		const selectors = functionSignatures.map((v) => iface.getFunction(v)?.selector);

		console.log(`  Functions to remove: ${functionSignatures.length}`);
		selectors.forEach((sel, i) => {
			console.log(`    ${functionSignatures[i]}: ${sel}`);
		});

		return {
			facetAddress: ethers.ZeroAddress,
			action: FacetCutAction.Remove,
			functionSelectors: selectors,
		};
	}

	// ========================================
	// Configure Upgrade Content
	// ========================================
	const cuts: FacetCut[] = [];

	// OperationsFacet upgrade: fix buybackLimit reduction logic
	cuts.push(await replaceFacet("OperationsFacet"));
	// ========================================
	// Execute Upgrade
	// ========================================
	if (cuts.length === 0) {
		console.log("\n⚠️  No facet cuts to execute. Exiting.\n");
		return;
	}

	console.log("\n✂️  Executing diamond cut...");
	console.log(`  Cuts: ${cuts.length}`);

	const diamondCut = await ethers.getContractAt("IDiamondCut", DIAMOND_ADDRESS, deployer);

	// Optional: if initialization is needed during upgrade
	const initAddress = ethers.ZeroAddress;
	const initCalldata = "0x";

	// If initialization is needed, uncomment the following code:
	// const InitContract = await ethers.getContractFactory("UpgradeInit", deployer);
	// const initInstance = await InitContract.deploy();
	// await initInstance.waitForDeployment();
	// const initAddress = await initInstance.getAddress();
	// const initCalldata = initInstance.interface.encodeFunctionData("init", [/* args */]);

	const tx = await diamondCut.diamondCut(cuts, initAddress, initCalldata);
	console.log(`  Tx: ${tx.hash}`);

	const receipt = await tx.wait();
	if (!receipt || receipt.status === 0) {
		throw new Error(`Diamond cut failed: ${tx.hash}`);
	}

	console.log(`✅ Diamond cut completed`);

	// ========================================
	// Verify Upgrade
	// ========================================
	console.log("\n🔍 Verifying upgrade...");
	const loupe = await ethers.getContractAt("DiamondLoupeFacet", DIAMOND_ADDRESS, deployer);
	const facets = await loupe.facets();

	interface FacetInfo {
		facetAddress: string;
		functionSelectors: string[];
	}

	console.log(`  Total facets: ${facets.length}`);
	(facets as FacetInfo[]).forEach((facet) => {
		console.log(`    ${facet.facetAddress}: ${facet.functionSelectors.length} functions`);
	});

	console.log(`\n${"=".repeat(60)}`);
	console.log("✅ UPGRADE COMPLETE");
	console.log(`${"=".repeat(60)}\n`);
}

// Execute upgrade
if (require.main === module) {
	main()
		.then(() => process.exit(0))
		.catch((error) => {
			console.error(error);
			process.exitCode = 1;
		});
}

export { main as upgradeDiamond };
