import { ethers } from "hardhat";

const IMPLEMENTATION_SLOT = "0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc";

async function getImplementation(proxyAddress: string) {
  const code = await ethers.provider.getCode(proxyAddress);
  if (code === "0x") return null;
  const storage = await ethers.provider.getStorage(proxyAddress, IMPLEMENTATION_SLOT);
  return "0x" + storage.slice(26);
}

async function main() {
    const network = await ethers.provider.getNetwork();
    console.log(`Network: ${network.name} (${network.chainId})`);

    // Add addresses based on network
    let proxies: string[] = [];
    if (network.chainId === 56n) { // BSC Mainnet
        proxies = [
            "0xC7bd47F269B1522950a222847185465286DecECe", // GameVault
            "0x87e939585F99f83D2953b42EF4b7d76E1646B5D9"  // OperationsVault
        ];
    } else if (network.chainId === 11155111n) { // Sepolia
        proxies = [
            "0x3e5F1b8f92BF70b9e70be97459c66E05bC2fe112", // GameVault
            "0xaBe06099026FbA7923283Fc8FFaeE916F9289e7F"  // OperationsVault
        ];
    }

    for (const proxy of proxies) {
        const impl = await getImplementation(proxy);
        console.log(`Proxy: ${proxy} -> Impl: ${impl}`);
    }
}

main().catch(console.error);
