# Complete Deployment & Usage Guide 🚀

## 📋 Prerequisites

1. **Sui CLI** installed and configured
2. **Wallet** with testnet SUI for gas fees  
3. **Testnet USDC** from [Circle's faucet](https://faucet.circle.com)

## 🏗️ Step 1: Build and Deploy

```bash
# Clone repository
git clone <your-repo>
cd my_stablecoin

# Build the contract
sui move build

# Deploy to testnet
sui client publish --gas-budget 100000000
```

**Expected Output:**
```
✅ Package ID: 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a
✅ USDCVault: 0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b
✅ VaultAdminCap: 0xeca446ac0252d70c4bcb53420c3fcef4dec9b420a79f83eaae282751466eb61a
✅ TreasuryCap: 0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f
✅ UsedTxRegistry: 0xce2f61c75ec6a70c9d280eb84bf36b5aeeb532c0a7e6195bd6212d2b62324b3e
```

## 🪙 Step 2: Get Test USDC

Visit [Circle's Faucet](https://faucet.circle.com):
1. Select **Sui Testnet**
2. Enter your wallet address: `0x28893a7a7fce7d54d051e76e88543772716b5deb0bd078db955940c09683447d`
3. Request **10 USDC**
4. Wait for confirmation

## 🔍 Step 3: Find Your USDC Coin

```bash
# List all your objects
sui client objects

# Look for USDC coin - example:
# ObjectID: 0x8633d248ac125cddd4e15a3fcc6103e3abd36a64f5147e8a0934cc56829a2706
# ObjectType: 0x252b...::usdc::USDC
```

## 💰 Step 4: Mint Stablecoin

```bash
# Replace <USDC_COIN_ID> with your actual USDC coin ID
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function mint_from_usdc \
  --args \
    0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f \
    0xce2f61c75ec6a70c9d280eb84bf36b5aeeb532c0a7e6195bd6212d2b62324b3e \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    <USDC_COIN_ID> \
    "your-unique-tx-hash" \
  --gas-budget 50000000
```

**✅ Success Indicators:**
- Transaction succeeds
- New MY_STABLECOIN coin created
- USDC coin consumed
- MintEvent emitted

## 🔍 Step 5: Verify Vault State

```bash
# Check vault contents
sui client object 0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b
```

**Expected Output:**
```
fields:
  usdc_balance: 10000000        # 10 USDC locked
  total_stablecoin_supply: 10000000  # 10 MY_STABLECOIN issued
```

## 🔄 Step 6: Find Your MY_STABLECOIN

```bash
# List your objects again
sui client objects

# Look for MY_STABLECOIN - example:
# ObjectType: 0x85aa...::my_stablecoin::MY_STABLECOIN
# ObjectID: 0xfe5937d0261aa1cfc5677e7d19a15e4b30209c63d8459bdeaeccb93389d8085f
```

## 💸 Step 7: Redeem for USDC

```bash
# Replace <MY_STABLECOIN_ID> with your actual MY_STABLECOIN coin ID
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function redeem_for_usdc \
  --args \
    0xaa072e937e80c2f8ca6761a7488afc64bbe58683dfecfaf1566c5c07f71f1b1f \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    <MY_STABLECOIN_ID> \
    "your-unique-tx-hash" \
  --gas-budget 50000000
```

**✅ Success Indicators:**
- Transaction succeeds
- New USDC coin created in your wallet
- MY_STABLECOIN coin burned/deleted
- RedeemEvent emitted

## 🔍 Step 8: Verify Final State

```bash
# Check vault is empty
sui client object 0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b
```

**Expected Output:**
```
fields:
  usdc_balance: 0              # Vault empty
  total_stablecoin_supply: 0   # No stablecoins in circulation
```

## 🚨 Emergency Admin Functions

### Withdraw USDC (Admin Only)

```bash
# Emergency withdraw (only works with VaultAdminCap)
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function emergency_withdraw_usdc \
  --args \
    0xeca446ac0252d70c4bcb53420c3fcef4dec9b420a79f83eaae282751466eb61a \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
    1000000 \
  --gas-budget 50000000
```

### Check Vault Balance (Read-Only)

```bash
# Get current vault USDC balance
sui client call \
  --package 0x85aa62a3e4632c2cb8a7c02f3db5fcb5bef017330bb37d2763bda51112e5712a \
  --module my_stablecoin \
  --function get_vault_balance \
  --args \
    0x291ad417cb5e1efad1e5ed733fa6360429aab6b54e23843029a310456090df8b \
  --gas-budget 10000000
```

## 📊 Real Transaction Examples

### Successful Mint Transaction
- **Transaction**: `G3b3JpnucNiFMryCRYwrwos8KjGwed6bSTGjuwQQh3LV`
- **Result**: 10 USDC → 10 MY_STABLECOIN
- **Vault**: USDC properly locked

### Successful Redeem Transaction  
- **Transaction**: `8W3Q5t4CbUNncAbA28qViy5aPDf1v2xQiXoRK9bCPr8Y`
- **Result**: 10 MY_STABLECOIN → 10 USDC
- **Vault**: USDC properly released

## 🔧 Troubleshooting

### "Object does not exist"
- **Cause**: Using wrong object ID or object was consumed
- **Solution**: Re-run `sui client objects` to get current IDs

### "Insufficient vault balance"
- **Cause**: Trying to redeem more than vault contains
- **Solution**: Check vault state and redeem correct amount

### "Transaction already used"
- **Cause**: Reusing same transaction hash
- **Solution**: Use unique transaction hash for each mint

### "Module not found"
- **Cause**: Wrong package ID
- **Solution**: Use correct package ID from deployment

## 🎯 Key Takeaways

1. **✅ USDC is Actually Locked**: Vault properly holds backing collateral
2. **✅ 1:1 Backing**: Perfect ratio maintained between USDC and stablecoins
3. **✅ Admin Controls**: Emergency functions available for vault management
4. **✅ Event Logging**: All operations emit events for transparency
5. **✅ Replay Protection**: Transaction hashes prevent double-spending

## 📈 Success Metrics

- **Deployment**: ✅ Contract deployed successfully
- **Mint**: ✅ USDC locked, stablecoin issued
- **Vault**: ✅ Proper balance tracking
- **Redeem**: ✅ USDC released, stablecoin burned
- **Clean State**: ✅ Vault empty after full redemption

**Your stablecoin is working perfectly! 🎉**