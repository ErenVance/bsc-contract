import type { Signer } from "ethers";
import { ethers } from "hardhat";
import type { FacetCut } from "../lib/diamond";

/**
 * Execute Diamond Cut
 * @param diamondAddress Diamond contract address
 * @param cuts FacetCut array
 * @param initAddress Initialization contract address
 * @param initCalldata Initialization call data
 * @param signer Signer
 */
export async function executeDiamondCut(
  diamondAddress: string,
  cuts: FacetCut[],
  initAddress: string = ethers.ZeroAddress,
  initCalldata: string = "0x",
  signer?: Signer
): Promise<void> {
  console.log("\n✂️  Executing diamond cut...");
  console.log(`  Diamond: ${diamondAddress}`);
  console.log(`  Cuts: ${cuts.length} facets`);
  console.log(`  Init: ${initAddress}`);

  const diamondCut = await ethers.getContractAt("IDiamondCut", diamondAddress, signer);
  const tx = await diamondCut.diamondCut(cuts, initAddress, initCalldata, {
    gasLimit: 15_000_000, // Reduced from 30M to fit block limits
  });

  console.log(`  Tx: ${tx.hash}`);

  const receipt = await tx.wait();

  if (!receipt || receipt.status === 0) {
    throw new Error(`Diamond cut failed: ${tx.hash}`);
  }

  console.log(`✅ Diamond cut completed\n`);
}

/**
 * Verify Diamond deployment
 * @param diamondAddress Diamond address
 * @param expectedFacets Expected number of Facets
 * @param signer Signer
 */
export async function verifyDiamond(
  diamondAddress: string,
  expectedFacets: number,
  signer?: Signer
): Promise<void> {
  console.log("\n🔍 Verifying diamond...");

  const loupe = await ethers.getContractAt("DiamondLoupeFacet", diamondAddress, signer);
  const facets = await loupe.facets();

  console.log(`  Expected facets: ${expectedFacets}`);
  console.log(`  Actual facets: ${facets.length}`);

  if (facets.length !== expectedFacets) {
    throw new Error(`Facet count mismatch! Expected ${expectedFacets}, got ${facets.length}`);
  }

  console.log(`✅ Diamond verified\n`);
}
