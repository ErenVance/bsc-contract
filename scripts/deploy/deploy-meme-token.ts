import hre, { ethers } from "hardhat";

const TOKEN_CONFIG = {
	name: "Max Token",
	symbol: "Max",
	decimals: 18,
	initialSupply: "1000000000",
};

async function main() {
	console.log("\n🎭 Deploying MemeToken...");
	console.log(`   Network: ${hre.network.name}`);

	const [deployer] = await ethers.getSigners();
	const deployerAddress = await deployer.getAddress();
	console.log(`   Deployer: ${deployerAddress}`);

	const balance = await ethers.provider.getBalance(deployerAddress);
	console.log(`   Balance: ${ethers.formatEther(balance)} ETH\n`);

	const MemeToken = await ethers.getContractFactory("MemeToken", deployer);
	const initialSupply = ethers.parseUnits(TOKEN_CONFIG.initialSupply, TOKEN_CONFIG.decimals);

	console.log("📝 Deploying MemeToken contract...");
	console.log(`   Name: ${TOKEN_CONFIG.name}`);
	console.log(`   Symbol: ${TOKEN_CONFIG.symbol}`);
	console.log(`   Decimals: ${TOKEN_CONFIG.decimals}`);
	console.log(`   Initial Supply: ${TOKEN_CONFIG.initialSupply} ${TOKEN_CONFIG.symbol}`);

	const memeToken = await MemeToken.deploy(TOKEN_CONFIG.name, TOKEN_CONFIG.symbol, initialSupply);
	await memeToken.waitForDeployment();
	const memeTokenAddress = await memeToken.getAddress();

	console.log(`\n✅ MemeToken deployed: ${memeTokenAddress}`);

	const { deployments, artifacts } = hre;
	const { save } = deployments;
	const memeArtifact = await artifacts.readArtifact("MemeToken");

	await save("MemeToken", {
		address: memeTokenAddress,
		abi: memeArtifact.abi,
	});
	console.log("✅ MemeToken saved to deployments\n");

	console.log("📋 Next steps:");
	console.log(`   1. Add memeToken address to network config:`);
	console.log(`      "memeToken": "${memeTokenAddress}"`);
	console.log(`   2. Redeploy Diamond or update memeToken via AdminFacet\n`);
}

main()
	.then(() => process.exit(0))
	.catch((error) => {
		console.error(error);
		process.exit(1);
	});
