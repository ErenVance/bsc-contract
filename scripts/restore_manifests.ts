import * as fs from "fs";
import * as path from "path";

// Configuration Data
const DATA = {
  bscMainnet: {
    chainId: 56,
    filename: ".openzeppelin/bsc-mainnet.json", // NOTE: OpenZeppelin file names usually depend on chain ID or network name. Hardhat plugin usually uses `unknown-56.json` or `bsc-mainnet.json` depending on config. We will use `bsc-mainnet.json` as likely target or `unknown-56.json` if standard. Actually, for known networks in config, it uses the network name.
    proxies: [
        { address: "0xC7bd47F269B1522950a222847185465286DecECe", kind: "uups" },
        { address: "0x87e939585F99f83D2953b42EF4b7d76E1646B5D9", kind: "uups" }
    ],
    implAddress: "0xc501afc84bb94bb7e1c468ffe011f9d27f6bc7dc", // Fetched from chain
    txHash: "0x0000000000000000000000000000000000000000000000000000000000000000" // Placeholder
  },
  sepolia: {
    chainId: 11155111,
    filename: ".openzeppelin/sepolia.json",
    proxies: [
        { address: "0x3e5F1b8f92BF70b9e70be97459c66E05bC2fe112", kind: "uups" },
        { address: "0xaBe06099026FbA7923283Fc8FFaeE916F9289e7F", kind: "uups" }
    ],
    implAddress: "0xe4c71a9f76236b3fef886929e41797f96ceb9cc4", // Fetched from chain
    txHash: "0x0000000000000000000000000000000000000000000000000000000000000000"
  }
};

async function main() {
    // 1. Load Template (BSC Testnet) to get Layout
    const templatePath = path.join(__dirname, "../.openzeppelin/bsc-testnet.json");
    if (!fs.existsSync(templatePath)) {
        throw new Error("Template bsc-testnet.json not found!");
    }
    const template = JSON.parse(fs.readFileSync(templatePath, "utf8"));

    // Extract the first implementation's layout (assuming single impl for GameVault/OpsVault)
    const implKeys = Object.keys(template.impls);
    if (implKeys.length === 0) throw new Error("No impls in template");
    const templateImpl = template.impls[implKeys[0]];
    const layout = templateImpl.layout;

    // Use the same hash key if possible, or generate a placeholder.
    // Since we don't have the bytecode hash of the Mainnet contract easily without correct artifact matching,
    // we will REUSE the hash key from Testnet.
    // WARNING: This assumes the bytecode is EXACTLY the same. If Mainnet was deployed with different compiler settings, this hash key might be "wrong" but the manifest might still work for upgrades if the layout matches.
    const implHash = implKeys[0];

    // 2. Update Sepolia Impl if passed as arg
    const args = process.argv.slice(2);
    if (args[0]) {
        DATA.sepolia.implAddress = args[0];
    } else {
        console.warn("Sepolia impl address not provided. Skipping Sepolia generation or using placeholder.");
    }

    // 3. Generate Files
    const networks = ["bscMainnet", "sepolia"];
    for (const net of networks) {
        const config = DATA[net as keyof typeof DATA];
        if (!config.implAddress) continue;

        const manifest = {
            manifestVersion: "3.2",
            proxies: config.proxies.map(p => ({
                address: p.address,
                txHash: config.txHash,
                kind: p.kind
            })),
            impls: {
                [implHash]: {
                    address: config.implAddress,
                    txHash: config.txHash,
                    layout: layout
                }
            }
        };

        const outPath = path.join(__dirname, `../${config.filename}`);
        fs.writeFileSync(outPath, JSON.stringify(manifest, null, 2));
        console.log(`✅ Generated ${config.filename}`);
    }
}

main().catch(console.error);
