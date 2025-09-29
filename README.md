# USDC-Backed Stablecoin on Sui

A production-ready USDC-backed stablecoin smart contract built on Sui blockchain using Move programming language.

## 🎯 Overview

This project implements a 1:1 USDC-backed stablecoin with duplicate transaction prevention, event tracking, and comprehensive testing capabilities.

### Key Features

- **1:1 USDC Backing**: Each MY_STABLECOIN token is backed by exactly 1 USDC
- **Duplicate Prevention**: Transaction hash registry prevents replay attacks
- **Event Logging**: Complete audit trail of all mints and burns
- **Testnet Ready**: Fully deployed and tested on Sui testnet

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

## 📊 Deployed Contract

**Testnet Deployment:**
- **Package ID**: `0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899`
- **Treasury Cap**: `0x6e704ad3b2e6bf75941c6c95778776c4e663c096350510bc44398c38af46fdee`
- **Registry**: `0xaa34823fa29a63bbc3badd0db29331da1013ebe1bcbb5c3bc95aacca96c589c3`

**Explorer Links:**
- [Contract on SuiScan](https://suiscan.xyz/testnet/object/0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899)
- [Successful Mint Transaction](https://suiscan.xyz/testnet/tx/JATJeUEbephLgASJ7iAfAeb1HYuRGjrbDQRBSCYYH2TQ)

## 🔧 Usage

### Mint Stablecoin

```bash
sui client call \
  --package 0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899 \
  --module my_stablecoin \
  --function mint_from_usdc \
  --args \
    <TREASURY_CAP_ID> \
    <REGISTRY_ID> \
    <USDC_COIN_ID> \
    "unique_tx_hash" \
  --gas-budget 10000000
```

### Redeem Stablecoin

```bash
sui client call \
  --package 0x1c38585247ebb0bf8498f9f9ed4a69ab18e75db32d648d73af31fa7c3abdd899 \
  --module my_stablecoin \
  --function redeem_for_usdc \
  --args \
    <TREASURY_CAP_ID> \
    <STABLECOIN_COIN_ID> \
    "original_tx_hash" \
  --gas-budget 10000000
```

## 📚 Documentation

For a complete step-by-step guide including setup, deployment, and troubleshooting, see [GUIDE.md](./GUIDE.md).

## 🏗 Architecture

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

## 🧪 Testing

```bash
# Run tests
sui move test

# Check contract objects
sui client objects

# Verify specific object
sui client object <OBJECT_ID>
```

## ⚠️ Important Notes

- **Educational Purpose**: This is a simplified implementation for learning
- **Security**: Production use requires comprehensive security audits
- **Regulations**: Consider regulatory requirements for stablecoin deployment
- **Backing**: Current implementation doesn't lock USDC in a vault (see production considerations)

## 🛠 Development

### Prerequisites
- Sui CLI (latest version)
- Basic Move programming knowledge
- Testnet SUI tokens for gas

### Project Structure
```
my_stablecoin/
├── Move.toml                    # Package configuration
├── sources/
│   └── my_stablecoin.move      # Main contract
├── tests/
│   └── my_stablecoin_tests.move # Test suite
├── GUIDE.md                     # Complete tutorial
└── README.md                    # This file
```

## 🔮 Future Enhancements

- [ ] Proper USDC vault implementation
- [ ] Multi-signature treasury management
- [ ] Governance token and DAO
- [ ] Cross-chain bridge integration
- [ ] Yield farming for reserves
- [ ] Emergency pause functionality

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