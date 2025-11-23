#!/bin/bash

# Script untuk test contract yang sudah di-deploy

set -e

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Radioactive Asset Tracker Testing ===${NC}\n"

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${RED}Error: .env file not found!${NC}"
    exit 1
fi

# Load environment variables
source .env

# Check if required variables are set
if [ -z "$PRIVATE_KEY" ]; then
    echo -e "${RED}Error: PRIVATE_KEY not set in .env file!${NC}"
    exit 1
fi

if [ -z "$CONTRACT_ADDRESS" ]; then
    echo -e "${RED}Error: CONTRACT_ADDRESS not set in .env file!${NC}"
    echo "Please set CONTRACT_ADDRESS in .env file first"
    exit 1
fi

echo -e "${YELLOW}Contract Address: $CONTRACT_ADDRESS${NC}\n"
echo -e "${YELLOW}Running test script...${NC}\n"

# Run test script
forge script script/TestDeployment.s.sol:TestDeployment \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --broadcast \
  -vvvv \
  --legacy

echo -e "\n${GREEN}=== Testing Complete! ===${NC}"




