#!/bin/bash

# Script untuk deploy contract ke Lisk Sepolia testnet

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Radioactive Asset Tracker Deployment ===${NC}\n"

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${RED}Error: .env file not found!${NC}"
    echo "Please copy .env.example to .env and fill in your PRIVATE_KEY"
    exit 1
fi

# Load environment variables
source .env

# Check if PRIVATE_KEY is set
if [ -z "$PRIVATE_KEY" ]; then
    echo -e "${RED}Error: PRIVATE_KEY not set in .env file!${NC}"
    exit 1
fi

echo -e "${YELLOW}Deploying to Lisk Sepolia testnet...${NC}\n"

# Deploy contract
forge script script/DeployRadioactiveAssetTracker.s.sol:DeployRadioactiveAssetTracker \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --broadcast \
  -vvvv \
  --legacy

echo -e "\n${GREEN}=== Deployment Complete! ===${NC}"
echo -e "${YELLOW}Please save the contract address from the output above.${NC}"
echo -e "${YELLOW}Then update CONTRACT_ADDRESS in .env file and run: ./test.sh${NC}"




