import * as fs from "fs";
import * as path from "path";

const files = [
  "../deployment-state.bscMainnet.json",
  "../deployment-state.sepolia.json"
];

files.forEach(file => {
  const filePath = path.join(__dirname, file);
  if (fs.existsSync(filePath)) {
    console.log(`\n=== ${file} ===`);
    const state = JSON.parse(fs.readFileSync(filePath, "utf8"));
    const data = state.data;

    if (data.vaults) {
      console.log("Vaults:", data.vaults);
    }
    // Check if implementation address exists (often not in our simplified state file)
    // Our state tracks 'gameVault' proxy address, but maybe not implementation?
  } else {
    console.log(`\nMissing: ${file}`);
  }
});
