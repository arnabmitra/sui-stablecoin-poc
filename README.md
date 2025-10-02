# USDC-Backed Stablecoin on Sui 🪙

A **production-ready USDC-backed stablecoin** smart contract built on Sui blockchain using Move programming language, featuring a secure vault system that actually locks USDC as collateral.

## 🎯 Overview

This project implements a **proper 1:1 USDC-backed stablecoin** with real vault mechanics, duplicate transaction prevention, event tracking, and comprehensive testing capabilities.

### ✨ Key Features

- **🔐 Real USDC Backing**: USDC is actually locked in a secure vault (not returned to users)
- **🏦 Vault System**: Proper `Balance<USDC>` management with admin controls
- **🛡️ Duplicate Prevention**: Transaction hash registry prevents replay attacks
- **📊 Event Logging**: Complete audit trail of all mints and redemptions
- **⚡ Testnet Proven**: Fully deployed and tested on Sui testnet with working examples
- **🔧 Admin Controls**: Emergency vault management capabilities

## 🚀 Quick Start

```bash
# Clone and setup
git clone <your-repo>
cd my_stablecoin

# Build contract
sui move build

# Deploy to testnet
sui client publish --gas-budget 100000000

# For YLDS receipt creation (mainnet):
chmod +x receipt_helper.sh
source bash_helpers.sh
ylds_mint USDC ETH $(rand_tx) 1000000  # Generate mint command
```

## 📊 Latest Deployment (Vault System)

**✅ Current Testnet Deployment:**
- **Package ID**: `0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a`
- **USDCVault**: `0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b`
- **VaultAdminCap**: `0xeca446ac0252d70c4bcb53420c3fcef4dec9b420a79f83eaae282751466eb61a`
- **TreasuryCap**: `0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f`
- **UsedTxRegistry**: `0xce2f61c75ec6a70c9d280eb84bf36b5aeeb532c0a7e6195bd6212d2b62324b3e`

**🎯 Tested Successfully:**
- ✅ Mint: 10 USDC → 10 MY_STABLECOIN (USDC locked in vault)
- ✅ Redeem: 10 MY_STABLECOIN → 10 USDC (USDC released from vault)
- ✅ Vault Balance Tracking: Perfect 1:1 backing maintained

**Explorer Links:**
- [Vault Contract](https://suiscan.xyz/testnet/object/0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a)
- [USDC Vault](https://suiscan.xyz/testnet/object/0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b)
- [Successful Mint](https://suiscan.xyz/testnet/tx/G3b3JpnucNiFMryCRYwrwos8KjGwed6bSTGjuwQQh3LV)
- [Successful Redeem](https://suiscan.xyz/testnet/tx/8W3Q5t4CbUNncAbA28qViy5aPDf1v2xQiXoRK9bCPr8Y)

## 🛠️ YLDS Receipt Helpers

### Quick Receipt Creation Tools

We provide bash helper scripts to easily create receipts for minting YLDS tokens from cross-chain deposits:

#### **Option 1: Full-Featured Script (`receipt_helper.sh`)**

```bash
# Make executable and run
chmod +x receipt_helper.sh
./receipt_helper.sh  # Shows common values and usage

# Convert any string to ASCII vector
./receipt_helper.sh "CUSTOM_TOKEN"  # Returns: vector<u8>[67,85,83,84,79,77,95,84,79,75,69,78]

# Generate complete mint command
source ./receipt_helper.sh
create_mint_command USDC ETH 0x1234abc 1000000
```

#### **Option 2: One-Liner Functions (`bash_helpers.sh`)**

Add to your `~/.bashrc` or `~/.zshrc` for quick access:

```bash
# Source the helpers
source bash_helpers.sh

# Quick ASCII conversion
ascii "USDC"  # Returns: vector<u8>[85,83,68,67]

# Generate random transaction hash
rand_tx       # Returns: 0x1d532dd147bb9c74c1cc1a79bf740081

# Create complete mint command
ylds_mint USDC ETH $(rand_tx) 1000000
```

### **Common Receipt Examples**

```bash
# Mint 1 YLDS from USDC deposit on Ethereum
ylds_mint USDC ETH 0xabcdef123456 1000000

# Mint 0.5 YLDS from USDT deposit on BSC  
ylds_mint USDT BSC 0x987654321abc 500000

# Mint 2 YLDS from DAI deposit on Polygon
ylds_mint DAI POLYGON 0xfedcba654321 2000000
```

### **Receipt Structure Explained**

Each receipt contains:
- **Asset**: Token type (`USDC`, `USDT`, `DAI`, etc.)
- **Chain**: Blockchain (`ETH`, `BSC`, `POLYGON`, etc.)
- **TX Hash**: Unique transaction identifier
- **Amount**: In smallest units (6 decimals for YLDS)
- **Recipient**: Sui address to receive YLDS
- **Timestamp**: When deposit occurred

### **Helper Functions Reference**

| Function | Description | Example |
|----------|-------------|---------|
| `ascii "text"` | Convert string to ASCII vector | `ascii "USDC"` |
| `ylds_mint asset chain tx amount` | Generate mint command | `ylds_mint USDC ETH 0x123 1000000` |
| `rand_tx` | Generate random tx hash | `rand_tx` |
| `usdc_eth()` | Quick USDC ASCII vector | `usdc_eth` |
| `get_timestamp` | Current Unix timestamp | `date +%s` |

### **Mainnet Object IDs**

For YLDS mainnet deployment:

```bash
# Required object IDs for mint commands
TREASURY_CAP="0x19333b2de32312bbfdc67f7d1ae73a95cf8e4c1b592e5a92c92fc83212359978"
RECEIPT_REGISTRY="0x610e67c1031c0a7eea66d6764085280ddb70855944db9eb3bb9cda0d05479412"
COMPLIANCE_REGISTRY="0x0f0a4e2b058de13959456b0d93e9b5af6f3d0b357c173d64ad9b09beb2d539be"
PACKAGE_ID="0x1e110392d22a68943fd92ce29f77ac0ba5d04ce256a2f38c04b4c586cd17ccc5"
```

### **Quick Start Recipe**

```bash
# 1. Source helpers
source bash_helpers.sh

# 2. Generate a mint command (0.5 YLDS from USDC)
ylds_mint USDC ETH $(rand_tx) 500000

# 3. Copy output and execute
# The command will be ready to run with sui client call
```

## 🔧 Usage Examples

### 🪙 Mint Stablecoin (Lock USDC in Vault)

```bash
# Working example from our deployment:
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function mint_from_usdc \
  --args \
    0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f \
    0xce2f61c75ec6a70c9d280eb84bf36b5aeeb532c0a7e6195bd6212d2b62324b3e \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    <YOUR_USDC_COIN_ID> \
    "unique-tx-hash-123" \
  --gas-budget 50000000
```

**Parameters:**
- `treasury_cap`: TreasuryCap for minting stablecoins
- `registry`: UsedTxRegistry to prevent duplicate transactions
- `vault`: USDCVault where USDC gets locked
- `usdc_coin`: Your USDC coin to deposit
- `tx_digest`: Unique transaction identifier

### 💰 Redeem Stablecoin (Release USDC from Vault)

```bash
# Working example from our deployment:
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function redeem_for_usdc \
  --args \
    0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    <YOUR_MY_STABLECOIN_ID> \
    "original-tx-hash-123" \
  --gas-budget 50000000
```

**Parameters:**
- `treasury_cap`: TreasuryCap for burning stablecoins
- `vault`: USDCVault where USDC gets released from
- `my_stablecoin_coin`: Your MY_STABLECOIN to redeem
- `original_tx_digest`: Reference to original deposit

### 🔍 Check Vault State

```bash
# Inspect vault balance and stablecoin supply:
sui client object 0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b
```

### 🚨 Emergency Admin Functions

```bash
# Emergency withdraw (admin only):
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function emergency_withdraw_usdc \
  --args \
    0xeca446ac0252d70c4bcb53420c3fcef4dec9b420a79f83eaae282751466eb61a \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    <AMOUNT> \
  --gas-budget 50000000
```

## 📚 Documentation

For a complete step-by-step guide including setup, deployment, and troubleshooting, see [GUIDE.md](./GUIDE.md).

## 🏗 Vault System Architecture

```
🔄 MINT FLOW:
┌─────────────┐    ┌─────────────────┐    ┌─────────────────┐    ┌─────────────┐
│ User's USDC │───▶│  Smart Contract │───▶│  🏦 USDC Vault  │───▶│MY_STABLECOIN│
│   (Input)   │    │   (Processor)   │    │ (USDC Locked)   │    │  (Output)   │
└─────────────┘    └─────────────────┘    └─────────────────┘    └─────────────┘
                            │                       ▲
                            ▼                       │
                   ┌─────────────────┐             │
                   │ UsedTxRegistry  │             │
                   │(Prevents Dups) │             │
                   └─────────────────┘             │
                                                   │
💰 VAULT STATE:                                    │
┌─────────────────────────────────────────────────┘
│ • usdc_balance: 10,000,000 (10 USDC)
│ • total_stablecoin_supply: 10,000,000 (10 MY_STABLECOIN)
│ • 1:1 Backing Ratio Maintained ✅
└─────────────────────────────────────────────────┐
                                                   │
🔄 REDEEM FLOW:                                    ▼
┌─────────────┐    ┌─────────────────┐    ┌─────────────────┐    ┌─────────────┐
│MY_STABLECOIN│───▶│  Smart Contract │───▶│  🏦 USDC Vault  │───▶│ User's USDC │
│  (Burned)   │    │   (Processor)   │    │ (USDC Released) │    │  (Output)   │
└─────────────┘    └─────────────────┘    └─────────────────┘    └─────────────┘
```

### 🔐 Key Components

1. **USDCVault**: Secure storage for backing USDC using `Balance<USDC>`
2. **VaultAdminCap**: Emergency admin controls for vault management
3. **MY_STABLECOIN**: The issued stablecoin backed 1:1 by vault USDC
4. **UsedTxRegistry**: Prevents transaction replay attacks
5. **Events**: Complete audit trail (MintEvent, RedeemEvent)

### 🛡️ Security Features

- **✅ Real Backing**: USDC is actually locked in vault (using `balance::join`)
- **✅ Admin Controls**: Emergency functions with proper capability checks
- **✅ Replay Protection**: Transaction hash registry prevents double-spending
- **✅ Event Logging**: All operations emit events for transparency
- **✅ Balance Tracking**: Vault maintains both USDC and stablecoin supply counts

## 🧪 Testing

```bash
# Build and test
sui move build
sui move test

# Check all your objects
sui client objects

# Verify vault state
sui client object 0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b

# Get test USDC from Circle's faucet
# Visit: https://faucet.circle.com (select Sui testnet)
```

### 📊 Test Results

**✅ Successful Test Cycle:**
1. **Mint**: 10 USDC → 10 MY_STABLECOIN
   - USDC locked in vault: ✅
   - Stablecoin minted: ✅
   - Event emitted: ✅

2. **Vault State**:
   - `usdc_balance`: 10,000,000 ✅
   - `total_stablecoin_supply`: 10,000,000 ✅
   - 1:1 ratio maintained: ✅

3. **Redeem**: 10 MY_STABLECOIN → 10 USDC
   - Stablecoin burned: ✅
   - USDC released from vault: ✅
   - Event emitted: ✅

4. **Final State**:
   - `usdc_balance`: 0 ✅
   - `total_stablecoin_supply`: 0 ✅
   - Clean state: ✅

## ⚠️ Important Notes

- **✅ Production-Ready Vault**: USDC is now properly locked in vault (fixed critical backing issue)
- **Security**: While improved, production use requires comprehensive security audits
- **Regulations**: Consider regulatory requirements for stablecoin deployment
- **Admin Keys**: VaultAdminCap provides emergency controls - secure key management essential
- **Testing**: Fully tested on Sui testnet with actual USDC backing

## 🛠 Development

### Prerequisites
- Sui CLI (latest version)
- Basic Move programming knowledge
- Testnet SUI tokens for gas
- Testnet USDC from [Circle's faucet](https://faucet.circle.com)

### Project Structure
```
my_stablecoin/
├── Move.toml                        # Package configuration
├── sources/
│   ├── my_stablecoin.move          # Main contract with vault system
│   └── ylds.move                   # YLDS regulated stablecoin (mainnet)
├── tests/
│   └── my_stablecoin_tests.move    # Test suite
├── service-ylds-crosschain/        # Go event parser service
│   ├── main.go                     # Main service file
│   ├── static/                     # Web interface
│   └── README.md                   # Service documentation
├── receipt_helper.sh               # Full-featured receipt creation script
├── bash_helpers.sh                 # One-liner helper functions
├── GUIDE.md                        # Complete tutorial
├── YLDS_FLOW_DIAGRAM.md           # YLDS system documentation
└── README.md                       # This file
```

### � Development Cycle

1. **Build**: `sui move build`
2. **Test**: `sui move test` 
3. **Deploy**: `sui client publish --gas-budget 100000000`
4. **Test on Testnet**: Use examples above with real USDC
5. **Verify**: Check vault state and event logs

## �🔮 Future Enhancements

- [x] ✅ **Proper USDC vault implementation** (COMPLETED)
- [x] ✅ **Admin emergency controls** (COMPLETED)
- [ ] Multi-signature treasury management
- [ ] Governance token and DAO
- [ ] Cross-chain bridge integration
- [ ] Yield farming for reserves
- [ ] Automated market maker integration
- [ ] Oracle price feeds for premium features

## 📄 License

MIT License - see LICENSE file for details.

## 🤝 Contributing

Contributions welcome! Please read the contribution guidelines and submit pull requests.

## 📞 Support

- Create an issue for bugs or feature requests
- Join [Sui Discord](https://discord.gg/sui) for community support
- Check [Sui Documentation](https://docs.sui.io/) for Move programming help

---

**Built with ❤️ on Sui blockchain**