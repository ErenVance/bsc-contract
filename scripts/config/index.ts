/**
 * Configuration Loading Module
 *
 * Configuration source priority:
 * - JSON files: all game parameter configurations
 * - Environment variables: sensitive information only (private keys, token addresses)
 */

import * as fs from "node:fs";
import * as path from "node:path";
import { ethers } from "hardhat";
import type { DiamondDeployConfig } from "./types";

// Re-export types
export { DeploymentResult, DiamondDeployConfig } from "./types";

/**
 * List of fields that need to be converted to bigint
 */
const BIGINT_FIELDS = [
	"processAutoReinvestBounty",
	"progressRoundEndBounty",
	"distributeRoundPrizeBounty",
	"distributePeriodRewardsBounty",
	"activateRoundBounty",
	"startNextRoundBounty",
	"fundraisingAmountThreshold",
	"pricePerShare",
	"candyTapCost",
	"memeBuybackPrice",
	"memeBuybackLimit",
];

/**
 * Load network configuration file
 * @param network Network name
 * @returns Network configuration object
 */
export function loadNetworkConfig(network: string): Partial<DiamondDeployConfig> {
	const configPath = path.join(__dirname, "networks", `${network}.json`);

	if (!fs.existsSync(configPath)) {
		console.warn(`Warning: Config file does not exist: ${configPath}, falling back to localhost config`);
		const fallbackPath = path.join(__dirname, "networks", "localhost.json");
		if (!fs.existsSync(fallbackPath)) {
			throw new Error(`Config files do not exist: ${configPath} and ${fallbackPath}`);
		}
		return loadNetworkConfig("localhost");
	}

	try {
		const content = fs.readFileSync(configPath, "utf-8");
		const rawConfig = JSON.parse(content);

		// Filter out comment keys (keys starting with // or _)
		const config: Record<string, unknown> = {};
		for (const [key, value] of Object.entries(rawConfig)) {
			if (!key.startsWith("//") && !key.startsWith("_")) {
				config[key] = value;
			}
		}

		// Convert string-formatted bigint to actual bigint
		for (const field of BIGINT_FIELDS) {
			if (config[field] !== undefined) {
				config[field] = BigInt(config[field] as string);
			}
		}

		return config as Partial<DiamondDeployConfig>;
	} catch (error) {
		throw new Error(`Failed to load config file ${configPath}: ${error}`);
	}
}

/**
 * Get sensitive configuration from environment variables (token addresses only)
 * @returns Sensitive configuration object
 */
export function getSensitiveConfig(): { paymentToken?: string; memeToken?: string } {
	const config: { paymentToken?: string; memeToken?: string } = {};

	// Only read token addresses
	if (process.env.BSC_USDC_ADDRESS) {
		config.paymentToken = process.env.BSC_USDC_ADDRESS;
	}
	if (process.env.MEME_TOKEN_ADDRESS) {
		config.memeToken = process.env.MEME_TOKEN_ADDRESS;
	}

	return config;
}

/**
 * Load complete configuration
 * @param network Network name
 * @param deployer Deployer address
 * @returns Complete configuration object
 */
export function loadConfig(network: string, deployer: string): DiamondDeployConfig {
	// Load configuration from JSON file
	const networkConfig = loadNetworkConfig(network);

	// For mainnet, get token addresses from environment variables
	let sensitiveConfig: { paymentToken?: string; memeToken?: string } = {};
	if (network === "bscMainnet") {
		sensitiveConfig = getSensitiveConfig();
		if (!sensitiveConfig.paymentToken) {
			throw new Error("Mainnet deployment requires BSC_USDC_ADDRESS environment variable");
		}
	}

	// Build complete configuration (base values -> JSON config -> sensitive config)
	const baseConfig = {
		paymentToken: ethers.ZeroAddress,
		memeToken: ethers.ZeroAddress,
		gameVault: ethers.ZeroAddress,
		operationsVault: ethers.ZeroAddress,
		defaultAdmin: deployer,
	};

	// Merge configuration
	const config: DiamondDeployConfig = {
		...baseConfig,
		...networkConfig,
		defaultAdmin: deployer, // Ensure defaultAdmin is the deployer
	} as DiamondDeployConfig;

	// Apply sensitive configuration (mainnet token addresses)
	if (sensitiveConfig.paymentToken) {
		config.paymentToken = sensitiveConfig.paymentToken;
	}
	if (sensitiveConfig.memeToken) {
		config.memeToken = sensitiveConfig.memeToken;
	}

	return config;
}

/**
 * Get default configuration (for test overrides)
 * @param overrides Override configuration
 * @returns Configuration object
 * @deprecated Use loadConfig() instead
 */
export function getDefaultConfig(overrides: Partial<DiamondDeployConfig> = {}): DiamondDeployConfig {
	// Load localhost configuration as base
	const baseConfig = loadNetworkConfig("localhost");

	return {
		paymentToken: ethers.ZeroAddress,
		memeToken: ethers.ZeroAddress,
		gameVault: ethers.ZeroAddress,
		operationsVault: ethers.ZeroAddress,
		defaultAdmin: ethers.ZeroAddress,
		...baseConfig,
		...overrides,
	} as DiamondDeployConfig;
}
