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
├── Move.toml                     # Package configuration
├── sources/
│   └── my_stablecoin.move       # Main contract with vault system
├── tests/
│   └── my_stablecoin_tests.move # Test suite
├── GUIDE.md                      # Complete tutorial
└── README.md                     # This file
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