# Doomsday Ark Smart Contracts

A DeFi game built on **BNB Smart Chain (BSC)** using the EIP-2535 Diamond Standard for upgradeable smart contracts.

## Technology Stack

- **Blockchain**: BNB Smart Chain (primary) + EVM-compatible chains
- **Smart Contracts**: Solidity ^0.8.27
- **Architecture**: EIP-2535 Diamond Standard (modular upgradeable proxy)
- **Development**: Hardhat, OpenZeppelin libraries
- **Security**: UUPS upgradeable vaults, role-based access control, reentrancy protection

## Supported Networks

| Network | Chain ID | Description |
|---------|----------|-------------|
| **BNB Smart Chain Mainnet** | 56 | Production deployment |
| Sepolia | 11155111 | Testnet deployment |
| Localhost | 31337 | Local development |

## Contract Addresses

### BNB Smart Chain Mainnet (Chain ID: 56)

| Contract | Address |
|----------|---------|
| Diamond (Main) | `0x10aa928b98E92D88723c31f6B387cFAa14D1EcD8` |
| GameVault | `0xC7bd47F269B1522950a222847185465286DecECe` |
| OperationsVault | `0x87e939585F99f83D2953b42EF4b7d76E1646B5D9` |

### Sepolia Testnet (Chain ID: 11155111)

| Contract | Address |
|----------|---------|
| Diamond (Main) | `0xaC116826947a95e24B16Dd069675E6CD07504a03` |
| GameVault | `0x3e5F1b8f92BF70b9e70be97459c66E05bC2fe112` |
| OperationsVault | `0xaBe06099026FbA7274283Fc8FFaeE916F9289e7F` |

## Features

- **Gas-efficient Diamond Architecture**: Modular facet system optimized for BNB Smart Chain's low-cost transactions
- **Upgradeable Design**: EIP-2535 Diamond Standard allows seamless contract upgrades without migration
- **Secure Vault System**: UUPS proxy vaults with role-based access control (Admin, Pauser, Controller)
- **DeFi Game Mechanics**: Share-based rewards, multi-pool distribution, and automated lifecycle management
- **Multi-tier Reward System**: Construction pool, grand prize pool, period rewards, and operations allocation

## Architecture

```
src/
├── Diamond.sol              # Main proxy contract (EIP-2535)
├── facets/                  # Business logic modules
│   ├── PurchaseFacet.sol    # Share purchase logic
│   ├── RewardFacet.sol      # Reward claiming
│   ├── LifecycleFacet.sol   # Round/period management
│   ├── AdminFacet.sol       # Admin operations
│   └── ...                  # Other facets
├── libraries/               # Shared logic libraries
├── storage/                 # Diamond storage structures
├── vaults/                  # GameVault & OperationsVault (UUPS)
└── interfaces/              # Contract interfaces
```

## Quick Start

```bash
# Install dependencies
pnpm install

# Compile contracts
pnpm compile

# Run tests
pnpm test

# Deploy to BSC Mainnet
pnpm deploy:mainnet
```

## Deployment

See [scripts/README.md](./scripts/README.md) for detailed deployment and upgrade instructions.

## Security

- Reentrancy protection on all external calls
- Role-based access control for admin functions
- Timelock for sensitive operations
- Pausable functionality for emergency response

## License

MIT
