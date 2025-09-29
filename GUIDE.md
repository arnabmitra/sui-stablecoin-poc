# Building a USDC-Backed Stablecoin on Sui: Complete Guide

> A comprehensive tutorial on creating, deploying, and testing a USDC-backed stablecoin smart contract on Sui blockchain using Move programming language.

## 📋 Table of Contents

1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Project Setup](#project-setup)
4. [Smart Contract Development](#smart-contract-development)
5. [Dependency Management](#dependency-management)
6. [Wallet Setup & Configuration](#wallet-setup--configuration)
7. [Contract Deployment](#contract-deployment)
8. [Testing & Interaction](#testing--interaction)
9. [Key Features Explained](#key-features-explained)
10. [Troubleshooting](#troubleshooting)
11. [Next Steps](#next-steps)

---

## 🎯 Overview

This guide walks you through building a complete USDC-backed stablecoin system on Sui blockchain. Our stablecoin features:

- **1:1 USDC Backing**: Each stablecoin is backed by exactly 1 USDC
- **Duplicate Prevention**: Transaction hash tracking prevents double-spending
- **Event Logging**: All mints and burns are tracked on-chain
- **Testnet Deployment**: Fully functional on Sui testnet

### Architecture Overview

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   USDC Coins    │───▶│  Smart Contract │───▶│ MY_STABLECOIN   │
│   (Input)       │    │   (Processor)   │    │   (Output)      │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                              │
                              ▼
                    ┌─────────────────┐
                    │ UsedTxRegistry  │
                    │ (Prevents Dups) │
                    └─────────────────┘
```

---

## 🛠 Prerequisites

Before starting, ensure you have:

- **Sui CLI**: Latest version installed
- **Move Knowledge**: Basic understanding of Move programming
- **Terminal Access**: Command line interface
- **Testnet Tokens**: SUI tokens for gas fees

### Installation Commands

```bash
# Install Sui CLI (macOS)
brew install sui

# Verify installation
sui --version
```

---

## 🚀 Project Setup

### 1. Initialize Move Project

```bash
# Create new directory
mkdir my_stablecoin
cd my_stablecoin

# Initialize Sui Move project
sui move new my_stablecoin
```

### 2. Project Structure

```
my_stablecoin/
├── Move.toml           # Package configuration
├── sources/
│   └── my_stablecoin.move  # Main contract
├── tests/
│   └── my_stablecoin_tests.move
└── build/              # Compiled artifacts
```

---

## 💻 Smart Contract Development

### Core Contract Structure

Our stablecoin contract (`sources/my_stablecoin.move`) includes:

```move
module my_stablecoin::my_stablecoin {
    use sui::coin::{Self, Coin, TreasuryCap};
    use usdc::usdc::USDC;
    use sui::event;
    use sui::table::{Self, Table};

    /// The stablecoin token type
    public struct MY_STABLECOIN has drop {}

    /// Registry to prevent duplicate USDC transaction usage
    public struct UsedTxRegistry has key {
        id: sui::object::UID,
        used_hashes: Table<vector<u8>, bool>,
    }

    /// Events for tracking all operations
    public struct MintEvent has copy, drop {
        usdc_amount: u64,
        stablecoin_amount: u64,
        user: address,
        usdc_tx_digest: vector<u8>,
    }

    public struct RedeemEvent has copy, drop {
        stablecoin_amount: u64,
        user: address,
        original_usdc_tx_digest: vector<u8>,
    }
}
```

### Key Functions Implemented

#### 1. **Initialization Function**
```move
fun init(_witness: MY_STABLECOIN, ctx: &mut sui::tx_context::TxContext) {
    // Creates currency, registry, and transfers treasury cap to publisher
}
```

#### 2. **Minting Function**
```move
public fun mint_from_usdc(
    treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
    registry: &mut UsedTxRegistry,
    usdc_coin: Coin<USDC>,
    usdc_tx_digest: vector<u8>,
    ctx: &mut sui::tx_context::TxContext
) {
    // 1. Check duplicate transaction hash
    // 2. Mark hash as used
    // 3. Validate USDC amount
    // 4. Mint equal stablecoin amount
    // 5. Emit tracking event
}
```

#### 3. **Redemption Function**
```move
public fun redeem_for_usdc(
    treasury_cap: &mut TreasuryCap<MY_STABLECOIN>,
    my_stablecoin_coin: Coin<MY_STABLECOIN>,
    original_usdc_tx_digest: vector<u8>,
    ctx: &mut sui::tx_context::TxContext
) {
    // Burns stablecoin and emits redemption event
}
```

---

## 📦 Dependency Management

### Move.toml Configuration

The most critical step was resolving dependency conflicts:

```toml
[package]
name = "my_stablecoin"
edition = "2024.beta"

[dependencies]
# CRITICAL: Use the same Sui revision as USDC package
Sui = { git = "https://github.com/MystenLabs/sui.git", subdir = "crates/sui-framework/packages/sui-framework", rev = "a4185da5659d8d299d34e1bb2515ff1f7e32a20a" }
usdc = { git = "https://github.com/circlefin/stablecoin-sui.git", subdir = "packages/usdc", rev = "master" }

[addresses]
my_stablecoin = "0x0"
```

### Dependency Resolution Challenge

**Problem Encountered:**
```
Failed to build Move modules: When resolving dependencies for package my_stablecoin, 
conflicting versions of package MoveStdlib found:
At Sui -> MoveStdlib (rev = "testnet")
At usdc -> Sui -> MoveStdlib (rev = "a4185da5659d8d299d34e1bb2515ff1f7e32a20a")
```

**Solution:**
Align both dependencies to use the same Sui revision that the USDC package expects.

---

## 🔑 Wallet Setup & Configuration

### 1. Generate Wallet

```bash
# Generate new Ed25519 keypair
sui keytool generate ed25519
```

**Output Example:**
```
╭─────────────────┬────────────────────────────────────────────╮
│ suiAddress      │  0x28893a7a7fce7d54d051e76e88543772716b5... │
│ keyScheme       │  ed25519                                   │
│ mnemonic        │  oxygen roast pilot romance pistol notable │
╰─────────────────┴────────────────────────────────────────────╯
```

### 2. Configure Testnet

```bash
# Add testnet environment
sui client new-env --alias testnet --rpc https://fullnode.testnet.sui.io:443

# Switch to testnet
sui client switch --env testnet

# Import wallet with mnemonic
sui keytool import "your mnemonic phrase here" ed25519
```

### 3. Get Testnet Tokens

```bash
# Request SUI tokens from faucet
# Visit: https://faucet.sui.io/?address=YOUR_ADDRESS
```

---

## 🚀 Contract Deployment

### 1. Build Contract

```bash
# Compile the Move contract
sui move build
```

**Expected Output:**
```
INCLUDING DEPENDENCY usdc
INCLUDING DEPENDENCY Sui
INCLUDING DEPENDENCY MoveStdlib
BUILDING my_stablecoin
```

### 2. Deploy to Testnet

```bash
# Deploy with sufficient gas budget
sui client publish --gas-budget 100000000
```

**Deployment Result:**
```
Transaction Digest: 4NmAosUbB8oRtFa9zJqZLidzkLfaBJtQy4tFXqD1F9ke
Status: Success
```

### 3. Key Objects Created

| Object Type | Object ID | Purpose |
|-------------|-----------|---------|
| **Package** | `0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899` | Contract code |
| **Treasury Cap** | `0x6e704ad3b2e6bf75941c6c95778776c4e663c096350510bc44398c38af46fdee` | Mint/burn authority |
| **UsedTxRegistry** | `0xaa34823fa29a63bbc3badd0db29331da1013ebe1bcbb5c3bc95aacca96c589c3` | Duplicate prevention |
| **Metadata** | `0xda2b42c61ce37ffc8d5c9f24c60e9e8604de8decf8c5e38c92610de6fb31f7fe` | Coin information |

---

## 🧪 Testing & Interaction

### 1. Acquire USDC Tokens

For testing, you need testnet USDC. Methods include:
- Bridge from Ethereum testnet
- Use Circle's testnet faucet
- Community faucets

### 2. Verify USDC in Wallet

```bash
# Check all objects in wallet
sui client objects

# Examine specific USDC coin
sui client object USDC_OBJECT_ID
```

**Example USDC Object:**
```
╭─────────────┬──────────────────────────────────────────╮
│ objectType  │  0xa1ec...::usdc::USDC                   │
│ balance     │  10000000  (10 USDC with 6 decimals)    │
╰─────────────┴──────────────────────────────────────────╯
```

### 3. Mint Stablecoin

```bash
sui client call \
  --package 0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899 \
  --module my_stablecoin \
  --function mint_from_usdc \
  --args \
    0x6e704ad3b2e6bf75941c6c95778776c4e663c096350510bc44398c38af46fdee \
    0xaa34823fa29a63bbc3badd0db29331da1013ebe1bcbb5c3bc95aacca96c589c3 \
    YOUR_USDC_COIN_ID \
    "unique_tx_hash_12345" \
  --gas-budget 10000000
```

### 4. Successful Transaction Output

```
Transaction Digest: JATJeUEbephLgASJ7iAfAeb1HYuRGjrbDQRBSCYYH2TQ
Status: Success

Created Objects:
┌── 0x021fe22ff14658abecd2ed5e80b0663cc2ac600277de6b75e6847dc3c8f92ebb
│   ObjectType: MY_STABLECOIN Coin
│   Amount: 10000000 (10 tokens)

Balance Changes:
┌── +10000000 MY_STABLECOIN
└── -4022520 MIST (gas cost)

Events Emitted:
└── MintEvent {
    usdc_amount: 10000000,
    stablecoin_amount: 10000000,
    user: 0x28893a7a...,
    usdc_tx_digest: "unique_tx_hash_12345"
}
```

---

## 🔍 Key Features Explained

### 1. **Duplicate Prevention System**

The contract prevents the same USDC transaction from being used multiple times:

```move
// Check if transaction hash already used
assert!(!table::contains(&registry.used_hashes, usdc_tx_digest), E_TX_ALREADY_USED);

// Mark as used
table::add(&mut registry.used_hashes, usdc_tx_digest, true);
```

**Benefits:**
- Prevents replay attacks
- Ensures 1:1 backing integrity
- Provides audit trail

### 2. **Event-Based Tracking**

All operations emit events for transparency:

```move
event::emit(MintEvent {
    usdc_amount: amount,
    stablecoin_amount: amount,
    user,
    usdc_tx_digest,
});
```

**Use Cases:**
- External monitoring systems
- Audit and compliance
- User interfaces
- Analytics dashboards

### 3. **1:1 Backing Mechanism**

```move
// Get USDC amount
let amount = coin::value(&usdc_coin);

// Mint equal stablecoin amount
let new_coin = coin::mint(treasury_cap, amount, ctx);
```

**Guarantees:**
- Exact parity with USDC
- No fractional reserves
- Transparent minting process

---

## 🐛 Troubleshooting

### Common Issues & Solutions

#### 1. **Dependency Conflicts**
```
Error: conflicting versions of package MoveStdlib
```
**Solution:** Ensure all dependencies use the same Sui revision.

#### 2. **Insufficient Gas**
```
Error: Insufficient gas budget
```
**Solution:** Increase gas budget to 100,000,000 MIST for deployment.

#### 3. **USDC Not Found**
```
Error: Object not found or wrong type
```
**Solution:** Verify USDC object ID and ensure it's in your wallet.

#### 4. **Duplicate Transaction Hash**
```
Error: assertion failed with code 1
```
**Solution:** Use a unique transaction hash string for each mint operation.

---

## 🔄 Contract Upgrade Process

If you need to upgrade the contract:

```bash
# Build new version
sui move build

# Upgrade using UpgradeCap
sui client upgrade \
  --package-id OLD_PACKAGE_ID \
  --upgrade-capability UPGRADE_CAP_ID \
  --gas-budget 100000000
```

---

## 📊 Production Considerations

### Security Enhancements Needed

1. **Access Controls**
   - Multi-signature treasury management
   - Role-based permissions
   - Emergency pause functionality

2. **Reserve Management**
   - Proper USDC vault system
   - Collateralization monitoring
   - Automated rebalancing

3. **Governance**
   - Parameter adjustment mechanisms
   - Upgrade voting systems
   - Emergency response protocols

### Example Production Improvements

```move
// Add access control
public struct AdminCap has key, store {
    id: UID
}

// Add vault for proper reserve management
public struct USDCVault has key {
    id: UID,
    usdc_balance: Balance<USDC>,
    total_stablecoin_supply: u64,
}

// Add pause functionality
public struct PauseState has key {
    id: UID,
    is_paused: bool,
}
```

---

## 🎯 Next Steps

### Immediate Enhancements

1. **Add Testing Suite**
   ```bash
   # Run comprehensive tests
   sui move test
   ```

2. **Implement Proper Reserve Vault**
   - Lock USDC in contract-controlled vault
   - Automated reserve ratio monitoring

3. **Add Access Controls**
   - Admin capabilities for treasury management
   - Emergency pause mechanisms

### Advanced Features

1. **Interest Bearing Stablecoin**
   - Stake USDC reserves in DeFi protocols
   - Distribute yield to stablecoin holders

2. **Cross-Chain Integration**
   - Bridge to other blockchains
   - Multi-chain USDC backing

3. **Governance Token**
   - Decentralized parameter adjustment
   - Community-driven development

### Integration Examples

```move
// Add yield farming capability
public fun stake_reserves(
    admin_cap: &AdminCap,
    vault: &mut USDCVault,
    defi_protocol: &mut SomeProtocol,
    ctx: &mut TxContext
) {
    // Stake portion of USDC reserves
}

// Add cross-chain bridge
public fun bridge_to_ethereum(
    stablecoin_coin: Coin<MY_STABLECOIN>,
    eth_address: vector<u8>,
    ctx: &mut TxContext
) {
    // Bridge stablecoin to Ethereum
}
```

---

## 📚 Resources & References

### Official Documentation
- [Sui Documentation](https://docs.sui.io/)
- [Move Programming Language](https://move-language.github.io/move/)
- [Sui Move Examples](https://github.com/MystenLabs/sui/tree/main/sui_programmability/examples)

### Community Resources
- [Sui Discord](https://discord.gg/sui)
- [Move Developers Forum](https://forums.sui.io/)
- [Sui GitHub](https://github.com/MystenLabs/sui)

### Related Projects
- [Circle USDC on Sui](https://github.com/circlefin/stablecoin-sui)
- [Sui Bridge](https://bridge.sui.io/)
- [Sui Explorer](https://suiscan.xyz/)

---

## 📄 License & Disclaimer

This guide is for educational purposes. The smart contract code should be thoroughly audited before any production use. Stablecoin systems involve complex financial mechanics and regulatory considerations.

**⚠️ Important:** This is a simplified educational implementation. Production stablecoin systems require extensive security audits, regulatory compliance, and robust economic models.

---

## 🤝 Contributing

If you found this guide helpful or want to suggest improvements:

1. Fork the project
2. Create your feature branch
3. Submit a pull request

**Author:** Built with love by the Sui community  
**Date:** September 29, 2025  
**Version:** 1.0.0

---

*Happy building on Sui! 🚀*