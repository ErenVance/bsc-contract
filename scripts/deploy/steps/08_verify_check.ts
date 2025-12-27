import { ethers } from "hardhat";
import { FunctionFragment } from "ethers";
import { verifyDiamond } from "../diamond-cut";
import type { DeploymentStep } from "../runner";

interface VerificationError {
	field: string;
	expected: string;
	actual: string;
}

export const step: DeploymentStep = {
	id: "verify_check",
	name: "Verify Deployment",
	run: async (state) => {
		const diamondAddress = state.get<string>("diamond");
		const vaults = state.get<{ gameVault: string; operationsVault: string }>("vaults");
		const facetsMap = state.get<Record<string, string>>("facets");
		const tokens = state.get<{ U: string }>("tokens");

		if (!diamondAddress || !vaults || !facetsMap) {
			throw new Error("Missing critical state for verification");
		}

		const [deployer] = await ethers.getSigners();
		const deployerAddress = await deployer.getAddress();
		const errors: VerificationError[] = [];

		console.log("\n🔍 Running deployment verification...\n");

		// 1. Verify Diamond Facets Count
		const expectedFacetCount = 1 + Object.keys(facetsMap).length;
		await verifyDiamond(diamondAddress, expectedFacetCount, deployer);

		// 2. Verify Facet Function Routing
		console.log("📦 Verifying facet function routing...");
		const loupe = await ethers.getContractAt("DiamondLoupeFacet", diamondAddress, deployer);

		for (const [facetName, expectedAddress] of Object.entries(facetsMap)) {
			const facetContract = await ethers.getContractAt(facetName, expectedAddress);
			const funcFragment = facetContract.interface.fragments.find((f): f is FunctionFragment =>
				FunctionFragment.isFunction(f),
			);
			if (funcFragment) {
				const selector = funcFragment.selector;
				const actualFacetAddress = await loupe.facetAddress(selector);
				if (actualFacetAddress.toLowerCase() !== expectedAddress.toLowerCase()) {
					errors.push({
						field: `${facetName} routing`,
						expected: expectedAddress,
						actual: actualFacetAddress,
					});
				}
			}
		}
		console.log(`   Checked ${Object.keys(facetsMap).length} facets`);

		// 3. Verify Vaults
		console.log("🏦 Verifying vault configuration...");
		const viewFacet = await ethers.getContractAt("ViewFacet", diamondAddress, deployer);

		const storedOpsVault = await viewFacet.operationsVault();
		if (storedOpsVault.toLowerCase() !== vaults.operationsVault.toLowerCase()) {
			errors.push({
				field: "OperationsVault",
				expected: vaults.operationsVault,
				actual: storedOpsVault,
			});
		} else {
			console.log(`   ✅ OperationsVault: ${storedOpsVault}`);
		}

		const tokenConfig = await viewFacet.tokenConfig();
		if (tokenConfig.gameVault.toLowerCase() !== vaults.gameVault.toLowerCase()) {
			errors.push({
				field: "GameVault",
				expected: vaults.gameVault,
				actual: tokenConfig.gameVault,
			});
		} else {
			console.log(`   ✅ GameVault: ${tokenConfig.gameVault}`);
		}

		// 4. Verify Token Configuration
		console.log("🪙 Verifying token configuration...");
		if (tokens?.U) {
			if (tokenConfig.paymentToken.toLowerCase() !== tokens.U.toLowerCase()) {
				errors.push({
					field: "PaymentToken",
					expected: tokens.U,
					actual: tokenConfig.paymentToken,
				});
			} else {
				console.log(`   ✅ PaymentToken: ${tokenConfig.paymentToken}`);
			}
		}

		// 5. Verify Ownership
		console.log("👤 Verifying ownership...");
		const ownershipFacet = await ethers.getContractAt("OwnershipFacet", diamondAddress);
		const owner = await ownershipFacet.owner();

		if (owner.toLowerCase() !== deployerAddress.toLowerCase()) {
			errors.push({
				field: "Owner",
				expected: deployerAddress,
				actual: owner,
			});
		} else {
			console.log(`   ✅ Owner: ${owner}`);
		}

		// 6. Verify Key Game Config
		console.log("🎮 Verifying game configuration...");
		const isPaused = await viewFacet.isPaused();
		console.log(`   Game paused: ${isPaused}`);

		// 7. Test OperationsFacet is callable
		console.log("🔧 Testing OperationsFacet routing...");
		try {
			const buybackConfig = await viewFacet.memeBuybackConfig();
			console.log(
				`   ✅ memeBuybackConfig readable: price=${buybackConfig.memeBuybackPrice}, limit=${buybackConfig.memeBuybackLimit}`,
			);
		} catch (e) {
			errors.push({
				field: "memeBuybackConfig",
				expected: "readable",
				actual: `error: ${e instanceof Error ? e.message : String(e)}`,
			});
		}

		// Report Results
		console.log("\n" + "=".repeat(60));
		if (errors.length === 0) {
			console.log("✅ ALL VERIFICATIONS PASSED");
			console.log("=".repeat(60) + "\n");
		} else {
			console.log("❌ VERIFICATION FAILED");
			console.log("=".repeat(60));
			console.log("\nErrors found:\n");
			for (const err of errors) {
				console.log(`  ❌ ${err.field}`);
				console.log(`     Expected: ${err.expected}`);
				console.log(`     Actual:   ${err.actual}\n`);
			}
			throw new Error(`Deployment verification failed with ${errors.length} error(s). DO NOT USE THIS DEPLOYMENT!`);
		}
	},
};
