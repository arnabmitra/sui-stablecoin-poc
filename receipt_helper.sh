#!/bin/bash

# YLDS Receipt Helper - Convert strings to ASCII vectors for Sui CLI
# Usage: ./receipt_helper.sh "USDC" or source this file and use functions

# Function to convert string to ASCII vector format
to_ascii_vector() {
    local text="$1"
    local ascii_values=()
    
    # Convert each character to ASCII
    for (( i=0; i<${#text}; i++ )); do
        char="${text:$i:1}"
        ascii_val=$(printf "%d" "'$char")
        ascii_values+=("$ascii_val")
    done
    
    # Join with commas and wrap in vector format
    local joined=$(IFS=','; echo "${ascii_values[*]}")
    echo "vector<u8>[$joined]"
}

# Function to get current timestamp
get_timestamp() {
    date +%s
}

# Function to generate a random tx hash for testing
generate_test_txhash() {
    echo "0x$(openssl rand -hex 16)"
}

# Main function to display common values
show_common_values() {
    echo "=== YLDS Receipt Helper (Bash) ==="
    echo
    echo "Common Assets:"
    echo "USDC: $(to_ascii_vector "USDC")"
    echo "USDT: $(to_ascii_vector "USDT")"
    echo "DAI:  $(to_ascii_vector "DAI")"
    echo "WETH: $(to_ascii_vector "WETH")"
    echo
    echo "Common Chains:"
    echo "ETH:     $(to_ascii_vector "ETH")"
    echo "BSC:     $(to_ascii_vector "BSC")"
    echo "POLYGON: $(to_ascii_vector "POLYGON")"
    echo "ARBITRUM: $(to_ascii_vector "ARBITRUM")"
    echo
    echo "Example TX Hashes:"
    local test_hash1=$(generate_test_txhash)
    local test_hash2=$(generate_test_txhash)
    echo "$test_hash1: $(to_ascii_vector "$test_hash1")"
    echo "$test_hash2: $(to_ascii_vector "$test_hash2")"
    echo
    echo "Current Timestamp: $(get_timestamp)"
    echo
    echo "Usage:"
    echo "  to_ascii_vector \"your_string\"    # Convert any string"
    echo "  get_timestamp                     # Get current timestamp"
    echo "  generate_test_txhash             # Generate random tx hash"
}

# Function to create a complete mint command
create_mint_command() {
    local asset="$1"
    local chain="$2"
    local tx_hash="$3"
    local amount="$4"
    local recipient="${5:-0x28893a7a7fce7d54d051e76e88543772716b5deb0bd078db955940c09683447d}"
    local timestamp="${6:-$(get_timestamp)}"
    
    if [[ -z "$asset" || -z "$chain" || -z "$tx_hash" || -z "$amount" ]]; then
        echo "Usage: create_mint_command <asset> <chain> <tx_hash> <amount> [recipient] [timestamp]"
        echo "Example: create_mint_command USDC ETH 0x1234abc 1000000"
        return 1
    fi
    
    echo "sui client call \\"
    echo "  --package 0x1e110392d22a68943fd92ce29f77ac0ba5d04ce256a2f38c04b4c586cd17ccc5 \\"
    echo "  --module ylds \\"
    echo "  --function mint_from_receipt_args \\"
    echo "  --args \\"
    echo "    0x19333b2de32312bbfdc67f7d1ae73a95cf8e4c1b592e5a92c92fc83212359978 \\"
    echo "    0x610e67c1031c0a7eea66d6764085280ddb70855944db9eb3bb9cda0d05479412 \\"
    echo "    0x0f0a4e2b058de13959456b0d93e9b5af6f3d0b357c173d64ad9b09beb2d539be \\"
    echo "    '$(to_ascii_vector "$asset")' \\"
    echo "    '$(to_ascii_vector "$chain")' \\"
    echo "    '$(to_ascii_vector "$tx_hash")' \\"
    echo "    $amount \\"
    echo "    $recipient \\"
    echo "    $timestamp \\"
    echo "  --gas-budget 10000000"
}

# If script is run directly (not sourced), show common values
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    if [[ $# -eq 0 ]]; then
        show_common_values
    else
        # If arguments provided, convert the first one
        echo "$(to_ascii_vector "$1")"
    fi
fi