# Panduan Deployment ke Testnet

## Prerequisites

1. **Private Key**: Siapkan private key wallet yang memiliki testnet tokens (Lisk Sepolia)
2. **Environment Variables**: Set environment variables untuk deployment

## Setup Environment Variables

```bash
# Set private key (JANGAN commit ke git!)
export PRIVATE_KEY=your_private_key_here

# Set contract address setelah deployment (untuk testing)
export CONTRACT_ADDRESS=0x...
```

## Step 1: Deploy Contract

Deploy contract ke Lisk Sepolia testnet:

```bash
cd contract
forge script script/DeployRadioactiveAssetTracker.s.sol:DeployRadioactiveAssetTracker \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --broadcast \
  --verify \
  -vvvv
```

**Catatan**: 
- `--broadcast`: Mengirim transaksi ke network
- `--verify`: Verify contract di block explorer (opsional)
- `-vvvv`: Verbose output untuk debugging

Setelah deployment berhasil, **simpan contract address** yang ditampilkan di console.

## Step 2: Setup Roles

Setelah contract di-deploy, Anda perlu grant roles ke address yang akan digunakan untuk testing:

```bash
# Set contract address
export CONTRACT_ADDRESS=0x<your_contract_address>

# Grant roles menggunakan cast atau script terpisah
# Atau gunakan script TestDeployment yang akan setup roles otomatis
```

## Step 3: Run Test Script

Jalankan script uji coba untuk menguji semua fitur:

```bash
forge script script/TestDeployment.s.sol:TestDeployment \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --broadcast \
  -vvvv
```

Script ini akan:
1. Setup roles (Regulator, Facility1, Facility2)
2. Register asset baru
3. Initiate transfer
4. Confirm transfer
5. Update status ke WASTE
6. Update location
7. Regulator dispose asset

## Manual Testing dengan Cast

Anda juga bisa test secara manual menggunakan `cast`:

### 1. Register Asset
```bash
cast send $CONTRACT_ADDRESS \
  "registerAsset(address,bytes32,string,uint256,string)" \
  <facility_address> \
  $(cast keccak256 "SERIAL-12345") \
  "Co-60" \
  1000000 \
  "ipfs://QmTest123" \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --private-key $PRIVATE_KEY
```

### 2. Get Asset Info
```bash
cast call $CONTRACT_ADDRESS \
  "getAsset(uint256)" \
  1 \
  --rpc-url https://rpc.sepolia-api.lisk.com
```

### 3. Initiate Transfer
```bash
cast send $CONTRACT_ADDRESS \
  "initiateTransfer(uint256,address)" \
  1 \
  <recipient_address> \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --private-key $PRIVATE_KEY
```

## Troubleshooting

### Error: Insufficient funds
- Pastikan wallet memiliki cukup Lisk Sepolia testnet tokens
- Dapatkan testnet tokens dari faucet

### Error: Nonce too high
- Reset nonce atau tunggu beberapa saat

### Error: Contract verification failed
- Skip `--verify` flag jika tidak perlu verify
- Atau verify manual di block explorer

## Network Information

- **Network**: Lisk Sepolia Testnet
- **Chain ID**: 4202
- **RPC URL**: https://rpc.sepolia-api.lisk.com
- **Block Explorer**: https://sepolia-blockscout.lisk.com

## Security Notes

⚠️ **PENTING**: 
- JANGAN commit private key ke git
- Gunakan `.env` file dan tambahkan ke `.gitignore`
- Private key hanya untuk testnet, jangan gunakan mainnet private key




