#!/bin/bash

# YLDS Local Development Setup Script

echo "🚀 Setting up YLDS Local Development Environment"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if sui is installed
if ! command -v sui &> /dev/null; then
    echo -e "${RED}❌ Sui CLI is not installed. Please install it first.${NC}"
    exit 1
fi

# 1. Setup local environment
echo -e "${YELLOW}📡 Setting up Sui local environment...${NC}"
sui client new-env --alias local-fullnode --rpc http://localhost:9000

echo -e "${YELLOW}🔄 Switching to local environment...${NC}"
sui client switch --env local-fullnode

echo -e "${GREEN}✅ Current environment:${NC}"
sui client active-env

# 2. Get current address
echo -e "${YELLOW}📋 Getting current address...${NC}"
ADDRESS=$(sui client active-address)
echo -e "${GREEN}Address: $ADDRESS${NC}"

# 3. Deploy YLDS contract
echo -e "${YELLOW}📦 Deploying YLDS contract...${NC}"
cd "$(dirname "$0")/.."

DEPLOY_OUTPUT=$(sui client publish --gas-budget 100000000 2>&1)
echo "$DEPLOY_OUTPUT"

# Extract Package ID from deployment output
PACKAGE_ID=$(echo "$DEPLOY_OUTPUT" | grep -o "PackageID: 0x[a-f0-9]*" | head -1 | cut -d' ' -f2)

if [ -z "$PACKAGE_ID" ]; then
    echo -e "${RED}❌ Failed to extract Package ID from deployment${NC}"
    exit 1
fi

echo -e "${GREEN}✅ YLDS deployed! Package ID: $PACKAGE_ID${NC}"

# Extract object IDs
TREASURY_CAP=$(echo "$DEPLOY_OUTPUT" | grep -A5 "TreasuryCap" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")
RECEIPT_REGISTRY=$(echo "$DEPLOY_OUTPUT" | grep -A5 "ReceiptRegistry" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")
COMPLIANCE_REGISTRY=$(echo "$DEPLOY_OUTPUT" | grep -A5 "ComplianceRegistry" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")
ADMIN_CAP=$(echo "$DEPLOY_OUTPUT" | grep -A5 "YldsAdminCap" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")
COMPLIANCE_CAP=$(echo "$DEPLOY_OUTPUT" | grep -A5 "ComplianceManagerCap" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")
DENY_CAP=$(echo "$DEPLOY_OUTPUT" | grep -A5 "DenyCapV2" | grep "ObjectID:" | head -1 | grep -o "0x[a-f0-9]*")

# 4. Create .env file for Go service
echo -e "${YELLOW}⚙️  Creating .env file for Go service...${NC}"
cd service-ylds-crosschain

cat > .env << EOF
# YLDS Local Environment Configuration
SUI_RPC_URL=http://localhost:9000
PACKAGE_ID=$PACKAGE_ID
POLL_INTERVAL=5s
LOG_LEVEL=info

# Object IDs
TREASURY_CAP=$TREASURY_CAP
RECEIPT_REGISTRY=$RECEIPT_REGISTRY
COMPLIANCE_REGISTRY=$COMPLIANCE_REGISTRY
ADMIN_CAP=$ADMIN_CAP
COMPLIANCE_CAP=$COMPLIANCE_CAP
DENY_CAP=$DENY_CAP

# API Server
HTTP_PORT=8080
ENABLE_WEBSOCKET=true

# Event Filtering
TRACK_MINT_EVENTS=true
TRACK_BURN_EVENTS=true
TRACK_TRANSFER_EVENTS=true
TRACK_COMPLIANCE_EVENTS=true

# Your Address
ADDRESS=$ADDRESS
EOF

echo -e "${GREEN}✅ Created .env file with configuration${NC}"

# 5. Create command scripts
echo -e "${YELLOW}📝 Creating command scripts...${NC}"

# Mint command script
cat > mint_ylds.sh << EOF
#!/bin/bash
# Mint YLDS from receipt

AMOUNT=\${1:-1000000}  # Default 1 YLDS (1000000 with 6 decimals)
RECIPIENT=\${2:-$ADDRESS}  # Default to your address
TX_HASH_BYTES=\${3:-'vector<u8>[48,120,49,50,51,52,97,98,99,100,\$(date +%s)]'}  # Unique hash with timestamp

echo "🪙 Minting \$AMOUNT YLDS to \$RECIPIENT"

sui client call \\
  --package $PACKAGE_ID \\
  --module ylds \\
  --function mint_from_receipt_args \\
  --args \\
    $TREASURY_CAP \\
    $RECEIPT_REGISTRY \\
    $COMPLIANCE_REGISTRY \\
    'vector<u8>[85,83,68,67]' 'vector<u8>[69,84,72]' \$TX_HASH_BYTES \$AMOUNT \\
    \$RECIPIENT \\
    \$(date +%s) \\
  --gas-budget 20000000
EOF

# Burn command script
cat > burn_ylds.sh << EOF
#!/bin/bash
# Burn YLDS tokens

COIN_ID=\${1}

if [ -z "\$COIN_ID" ]; then
    echo "❌ Please provide YLDS coin object ID"
    echo "Usage: ./burn_ylds.sh <COIN_OBJECT_ID>"
    exit 1
fi

echo "🔥 Burning YLDS coin: \$COIN_ID"

sui client call \\
  --package $PACKAGE_ID \\
  --module ylds \\
  --function burn_ylds \\
  --args \\
    $TREASURY_CAP \\
    \$COIN_ID \\
  --gas-budget 10000000
EOF

# Add to allow list script
cat > add_to_allowlist.sh << EOF
#!/bin/bash
# Add address to allow list

ADDRESS_TO_ADD=\${1}

if [ -z "\$ADDRESS_TO_ADD" ]; then
    echo "❌ Please provide address to add"
    echo "Usage: ./add_to_allowlist.sh <ADDRESS>"
    exit 1
fi

echo "✅ Adding \$ADDRESS_TO_ADD to allow list"

sui client call \\
  --package $PACKAGE_ID \\
  --module ylds \\
  --function add_to_allow_list \\
  --args \\
    $COMPLIANCE_CAP \\
    $COMPLIANCE_REGISTRY \\
    \$ADDRESS_TO_ADD \\
  --gas-budget 10000000
EOF

# Make scripts executable
chmod +x mint_ylds.sh burn_ylds.sh add_to_allowlist.sh

echo -e "${GREEN}✅ Created command scripts${NC}"

# 6. Show summary
echo -e "${GREEN}"
echo "================================================"
echo "🎉 YLDS Local Setup Complete!"
echo "================================================"
echo -e "${NC}"
echo -e "${YELLOW}📋 Object IDs:${NC}"
echo "Package ID: $PACKAGE_ID"
echo "Treasury Cap: $TREASURY_CAP"
echo "Receipt Registry: $RECEIPT_REGISTRY"
echo "Compliance Registry: $COMPLIANCE_REGISTRY"
echo "Your Address: $ADDRESS"
echo ""
echo -e "${YELLOW}🔧 Available Commands:${NC}"
echo "• ./mint_ylds.sh [amount] [recipient]    - Mint YLDS tokens"
echo "• ./burn_ylds.sh <coin_id>               - Burn YLDS tokens"
echo "• ./add_to_allowlist.sh <address>       - Add address to allow list"
echo ""
echo -e "${YELLOW}🚀 Start Go Service:${NC}"
echo "go run main.go imports.go"
echo ""
echo -e "${YELLOW}📊 Web Interface:${NC}"
echo "http://localhost:8080"
echo ""
echo -e "${YELLOW}📡 API Endpoints:${NC}"
echo "• GET /health        - Service health"
echo "• GET /events        - All events"
echo "• GET /events/mint   - Mint events only"
echo "• GET /events/burn   - Burn events only"
echo "• GET /stats         - Statistics"
echo "• WS  /ws           - WebSocket live feed"

cd ..
echo -e "${GREEN}✅ Setup complete! You can now test YLDS locally.${NC}"