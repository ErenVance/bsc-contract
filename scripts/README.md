# Deployment Scripts

EIP-2535 Diamond deployment and upgrade scripts for **BNB Smart Chain (BSC)**.

## Directory Structure

```
scripts/
├── deploy/                # Deployment modules
│   ├── index.ts          # Main entry point
│   ├── runner.ts         # Step runner
│   ├── state.ts          # State management
│   ├── facets.ts         # Facet deployment
│   ├── vault.ts          # Vault deployment
│   ├── diamond-cut.ts    # Diamond cut execution
│   └── steps/            # Deployment steps (01-08)
├── upgrade/              # Upgrade scripts
├── config/               # Network configurations
│   └── networks/         # BSC mainnet, Sepolia, localhost
└── lib/                  # Utilities
```

## Quick Start

### Local Development

```bash
# Start local node
pnpm node

# Deploy (another terminal)
pnpm deploy:localhost
```

### Production Deployment

```bash
# BSC Mainnet
pnpm deploy:mainnet

# Sepolia Testnet
pnpm deploy:sepolia
```

## Upgrade Facets

```bash
# Set Diamond address
export DIAMOND_ADDRESS="0x..."

# Execute upgrade
pnpm upgrade:mainnet   # BSC mainnet
pnpm upgrade:localhost # Local
```

Edit `scripts/upgrade/index.ts` to configure facet changes:

```typescript
const cuts: FacetCut[] = [];
cuts.push(await replaceFacet("AdminFacet"));
cuts.push(await addFacet("NewFeatureFacet"));
```

## Configuration

### Environment Variables

| Variable | Description |
|----------|-------------|
| `BSC_USDC_ADDRESS` | Payment token (BSC mainnet) |
| `MEME_TOKEN_ADDRESS` | Meme token (BSC mainnet) |
| `DIAMOND_ADDRESS` | Diamond address (upgrades) |
| `PRIVATE_KEY` | Deployer private key |
| `BSC_RPC_URL` | BSC RPC endpoint |

### Network Configs

Network-specific parameters in `config/networks/`:
- `bscMainnet.json` - BSC mainnet configuration
- `sepolia.json` - Sepolia testnet configuration
- `localhost.json` - Local development

## References

- [EIP-2535: Diamonds](https://eips.ethereum.org/EIPS/eip-2535)
- [mudgen/diamond-3-hardhat](https://github.com/mudgen/diamond-3-hardhat)
