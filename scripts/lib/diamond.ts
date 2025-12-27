import type { Contract, ContractFactory } from "ethers";
import { ethers } from "hardhat";

/**
 * Diamond Utility Library
 * Reference: https://github.com/mudgen/diamond-3-hardhat
 */

export enum FacetCutAction {
  Add = 0,
  Replace = 1,
  Remove = 2,
}

export interface FacetCut {
  facetAddress: string;
  action: FacetCutAction;
  functionSelectors: string[];
}

/**
 * Get all function selectors from contract
 * @param contract Contract instance or factory
 * @returns Array of function selectors
 */
export function getSelectors(contract: Contract | ContractFactory): string[] {
  if (!contract || !contract.interface) {
    throw new Error("Invalid contract: interface not found");
  }

  const signatures: string[] = [];
  contract.interface.forEachFunction((func) => {
    // Exclude init function
    if (func.name !== "init") {
      signatures.push(func.selector);
    }
  });

  return signatures;
}

/**
 * Get selector from function signature
 * @param func Function signature, e.g., "transfer(address,uint256)"
 * @returns Function selector
 */
export function getSelector(func: string): string {
  const abiInterface = new ethers.Interface([func]);
  const fragment = ethers.FunctionFragment.from(func);
  return abiInterface.getFunction(fragment.name)?.selector;
}

/**
 * Remove specified function selectors from contract
 * @param selectors All selectors
 * @param signatures Array of function signatures to remove
 * @returns Filtered array of selectors
 */
export function removeSelectors(selectors: string[], signatures: string[]): string[] {
  const iface = new ethers.Interface(signatures.map(v => `function ${v}`));
  const toRemove: string[] = [];
  iface.forEachFunction((func) => {
    toRemove.push(func.selector);
  });
  return selectors.filter(v => !toRemove.includes(v));
}

/**
 * Find specified function selectors from contract
 * @param contract Contract instance or factory
 * @param signatures Array of function signatures to find
 * @returns Array of selectors
 */
export function findSelectors(contract: Contract | ContractFactory, signatures: string[]): string[] {
  const selectors = getSelectors(contract);
  const iface = new ethers.Interface(signatures.map(v => `function ${v}`));
  const toFind: string[] = [];
  iface.forEachFunction((func) => {
    toFind.push(func.selector);
  });
  return selectors.filter(v => toFind.includes(v));
}
