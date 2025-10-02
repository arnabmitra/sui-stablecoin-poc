# YLDS Receipt Helper - One-liner Bash Functions
# Add these to your ~/.bashrc or ~/.zshrc for quick access

# Convert any string to ASCII vector format
ascii() {
    local text="$1"
    local ascii_values=()
    for (( i=0; i<${#text}; i++ )); do
        char="${text:$i:1}"
        ascii_val=$(printf "%d" "'$char")
        ascii_values+=("$ascii_val")
    done
    local joined=$(IFS=','; echo "${ascii_values[*]}")
    echo "vector<u8>[$joined]"
}

# Quick mint command generator
ylds_mint() {
    local asset="$1"
    local chain="$2" 
    local tx_hash="$3"
    local amount="$4"
    local recipient="${5:-0x28893a7a7fce7d54d051e76e88543772716b5deb0bd078db955940c09683447d}"
    local timestamp="${6:-$(date +%s)}"
    
    echo "sui client call \\"
    echo "  --package 0x1e110392d22a68943fd92ce29f77ac0ba5d04ce256a2f38c04b4c586cd17ccc5 \\"
    echo "  --module ylds \\"
    echo "  --function mint_from_receipt_args \\"
    echo "  --args \\"
    echo "    0x19333b2de32312bbfdc67f7d1ae73a95cf8e4c1b592e5a92c92fc83212359978 \\"
    echo "    0x610e67c1031c0a7eea66d6764085280ddb70855944db9eb3bb9cda0d05479412 \\"
    echo "    0x0f0a4e2b058de13959456b0d93e9b5af6f3d0b357c173d64ad9b09beb2d539be \\"
    echo "    '$(ascii "$asset")' \\"
    echo "    '$(ascii "$chain")' \\"
    echo "    '$(ascii "$tx_hash")' \\"
    echo "    $amount \\"
    echo "    $recipient \\"
    echo "    $timestamp \\"
    echo "  --gas-budget 10000000"
}

# Generate random test transaction hash
rand_tx() {
    echo "0x$(openssl rand -hex ${1:-16})"
}

# Common presets
usdc_eth() { echo "vector<u8>[85,83,68,67]"; }
usdt_bsc() { echo "vector<u8>[85,83,68,84]"; }
eth_chain() { echo "vector<u8>[69,84,72]"; }
bsc_chain() { echo "vector<u8>[66,83,67]"; }

# Examples:
# ascii "USDC"                                    # Convert string to ASCII vector
# ylds_mint USDC ETH 0x123abc 1000000            # Generate complete mint command
# rand_tx                                        # Generate random tx hash
# usdc_eth                                       # Get USDC ASCII vector