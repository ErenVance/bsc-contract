import type { BaseContract, Signer } from "ethers";
import { ethers, upgrades } from "hardhat";

export interface VaultDeployResult {
  gameVault: BaseContract;
  gameVaultAddress: string;
  operationsVault: BaseContract;
  operationsVaultAddress: string;
}

/**
 * Deploy GameVault and OperationsVault (UUPS proxy)
 * Both Vaults use the same GameVault implementation, with Diamond as Controller
 * Diamond is set as Controller at deployment time, no subsequent authorization transaction needed
 *
 * @param deployer Deployer address (admin, pauser, upgrader)
 * @param diamondAddress Diamond address (controller)
 * @param signer Signer
 * @returns Contract instances and addresses for both Vaults
 */
export async function deployVaults(
  deployer: string,
  diamondAddress: string,
  signer?: Signer
): Promise<VaultDeployResult> {
  console.log("\n🏦 Deploying Vaults...");
  console.log(`   Controller (Diamond): ${diamondAddress}`);

  // Deploy GameVault - Diamond as controller
  console.log("   Deploying GameVault...");
  const GameVault = await ethers.getContractFactory("GameVault", signer);
  const gameVault = await upgrades.deployProxy(
    GameVault,
    [deployer, deployer, deployer, diamondAddress],
    {
      initializer: "initialize",
      kind: "uups",
    }
  );
  await gameVault.waitForDeployment();
  const gameVaultAddress = await gameVault.getAddress();
  console.log(`   ✅ GameVault: ${gameVaultAddress}`);

  // Deploy OperationsVault - Diamond as controller
  console.log("   Deploying OperationsVault...");
  const OperationsVault = await ethers.getContractFactory("OperationsVault", signer);
  const operationsVault = await upgrades.deployProxy(
    OperationsVault,
    [deployer, deployer, deployer, diamondAddress],
    {
      initializer: "initialize",
      kind: "uups",
    }
  );
  await operationsVault.waitForDeployment();
  const operationsVaultAddress = await operationsVault.getAddress();
  console.log(`   ✅ OperationsVault: ${operationsVaultAddress}\n`);

  return {
    gameVault,
    gameVaultAddress,
    operationsVault,
    operationsVaultAddress,
  };
}

/**
 * Deploy GameVault (UUPS proxy)
 * @param deployer Deployer address
 * @param controller Controller address (Diamond address), optional, defaults to deployer
 * @param signer Signer
 * @returns GameVault contract instance
 * @deprecated Use deployVaults() instead, which deploys both Vaults and reduces authorization transactions
 */
export async function deployGameVault(
  deployer: string,
  controller?: string,
  signer?: Signer
): Promise<BaseContract> {
  console.log("\n🏦 Deploying GameVault...");

  // If no controller is provided, use deployer as temporary controller
  // Later grant the actual Diamond address via grantControllerRole
  const controllerAddr = controller || deployer;

  const GameVault = await ethers.getContractFactory("GameVault", signer);
  const gameVault = await upgrades.deployProxy(
    GameVault,
    [deployer, deployer, deployer, controllerAddr],
    {
      initializer: "initialize",
      kind: "uups",
    }
  );
  await gameVault.waitForDeployment();

  const address = await gameVault.getAddress();
  console.log(`✅ GameVault: ${address}`);
  console.log(`   Controller: ${controllerAddr}\n`);

  return gameVault;
}

/**
 * Deploy OperationsVault (UUPS proxy)
 * Uses the same implementation as GameVault, but for separating operations funds
 *
 * @param deployer Deployer address (admin, pauser, upgrader)
 * @param diamondAddress Diamond address (controller)
 * @param signer Signer
 * @returns OperationsVault contract instance
 * @deprecated Use deployVaults() instead, which deploys both Vaults and reduces authorization transactions
 */
export async function deployOperationsVault(
  deployer: string,
  diamondAddress: string,
  signer?: Signer
): Promise<BaseContract> {
  console.log("\n🏦 Deploying OperationsVault...");

  const OperationsVault = await ethers.getContractFactory("OperationsVault", signer);
  const operationsVault = await upgrades.deployProxy(
    OperationsVault,
    [deployer, deployer, deployer, diamondAddress],
    {
      initializer: "initialize",
      kind: "uups",
    }
  );
  await operationsVault.waitForDeployment();

  const address = await operationsVault.getAddress();
  console.log(`✅ OperationsVault: ${address}`);
  console.log(`   Admin/Pauser/Upgrader: ${deployer}`);
  console.log(`   Controller (Diamond): ${diamondAddress}\n`);

  return operationsVault;
}

/**
 * Grant CONTROLLER_ROLE of GameVault to Diamond
 * @param gameVaultAddress GameVault address
 * @param diamondAddress Diamond address
 * @param signer Signer
 * @deprecated Use deployVaults() to set controller at deployment time, this function is not needed
 */
export async function grantControllerRole(
  gameVaultAddress: string,
  diamondAddress: string,
  signer?: Signer
): Promise<void> {
  console.log("\n🔑 Granting CONTROLLER_ROLE...");
  console.log(`  GameVault: ${gameVaultAddress}`);
  console.log(`  Diamond: ${diamondAddress}`);

  const gameVault = await ethers.getContractAt("GameVault", gameVaultAddress, signer);
  const CONTROLLER_ROLE = ethers.keccak256(ethers.toUtf8Bytes("CONTROLLER_ROLE"));

  const tx = await gameVault.grantRole(CONTROLLER_ROLE, diamondAddress);
  console.log(`  Tx: ${tx.hash}`);

  await tx.wait();
  console.log(`✅ Role granted\n`);
}
