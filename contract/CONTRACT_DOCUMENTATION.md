# Dokumentasi Smart Contract: Radioactive Asset Tracker

## 📋 Daftar Isi

1. [Overview](#overview)
2. [Arsitektur Contract](#arsitektur-contract)
3. [Interface Contract](#interface-contract)
4. [Main Contract](#main-contract)
5. [Fitur Utama](#fitur-utama)
6. [Security Features](#security-features)
7. [Usage Examples](#usage-examples)
8. [State Machine](#state-machine)
9. [Events](#events)
10. [API Reference](#api-reference)

---

## Overview

**RadioactiveAssetTracker** adalah smart contract berbasis ERC721 yang dirancang untuk melacak siklus hidup bahan radioaktif dan limbah nuklir menggunakan teknologi blockchain. Contract ini mengimplementasikan konsep **RWA (Real World Assets)** di mana setiap wadah bahan radioaktif direpresentasikan sebagai NFT yang tidak dapat dipalsukan.

### Tujuan Utama

- ✅ **Mencegah Pembuangan Ilegal**: Setiap bahan radioaktif memiliki jejak audit yang jelas
- ✅ **Chain of Custody**: Rantai kepemilikan yang immutable dan transparan
- ✅ **Regulatory Compliance**: Memudahkan pengawasan oleh regulator (BAPETEN)
- ✅ **GPS Tracking**: Pelacakan lokasi pada setiap transfer
- ✅ **Digital Handshake**: Two-step transfer mechanism untuk memastikan penerimaan fisik

### Teknologi yang Digunakan

- **ERC721**: Standard NFT untuk representasi aset
- **OpenZeppelin**: Library untuk security dan best practices
- **Access Control**: Role-based permission system
- **ReentrancyGuard**: Proteksi terhadap reentrancy attacks

---

## Arsitektur Contract

```
┌─────────────────────────────────────────────────────────┐
│         RadioactiveAssetTracker (Main Contract)        │
├─────────────────────────────────────────────────────────┤
│  Inheritance:                                           │
│  ├── ERC721 (OpenZeppelin)                              │
│  ├── ERC721URIStorage (OpenZeppelin)                    │
│  ├── AccessControl (OpenZeppelin)                       │
│  ├── ReentrancyGuard (OpenZeppelin)                     │
│  └── IRadioactiveAssetTracker (Custom Interface)       │
├─────────────────────────────────────────────────────────┤
│  State Variables:                                        │
│  ├── _nextTokenId: uint256                              │
│  ├── _assets: mapping(uint256 => RadioactiveAsset)      │
│  └── _pendingTransfers: mapping(uint256 => PendingTransfer)│
├─────────────────────────────────────────────────────────┤
│  Roles:                                                  │
│  ├── ADMIN_ROLE                                          │
│  ├── REGULATOR_ROLE                                      │
│  └── REGISTERED_FACILITY_ROLE                            │
└─────────────────────────────────────────────────────────┘
```

---

## Interface Contract

### `IRadioactiveAssetTracker.sol`

Interface contract mendefinisikan struktur data, enum, events, dan function signatures yang harus diimplementasikan oleh contract utama.

#### 1. Enum: `AssetStatus`

```solidity
enum AssetStatus {
    REGISTERED,    // 0: Asset baru didaftarkan
    IN_TRANSIT,    // 1: Asset sedang dalam perjalanan
    ACTIVE_USE,    // 2: Asset sedang digunakan aktif
    WASTE,         // 3: Asset sudah menjadi limbah
    DISPOSED       // 4: Asset sudah dibuang/disimpan permanen (terminal)
}
```

**Penjelasan:**
- `REGISTERED`: Status awal saat aset baru didaftarkan ke sistem
- `IN_TRANSIT`: Status saat aset sedang dalam proses transfer (menunggu konfirmasi)
- `ACTIVE_USE`: Status saat aset sedang digunakan di fasilitas (RS/industri)
- `WASTE`: Status saat aset sudah habis pakai dan menjadi limbah
- `DISPOSED`: Status terminal saat limbah sudah dibuang/disimpan permanen

#### 2. Struct: `RadioactiveAsset`

```solidity
struct RadioactiveAsset {
    uint256 id;                    // Unique token ID (NFT ID)
    bytes32 serialNumberHash;      // Hash dari nomor seri fisik wadah
    string isotopeType;            // Jenis isotop (e.g., "Co-60", "Cs-137")
    uint256 activityLevel;         // Tingkat radioaktivitas dalam Becquerel (Bq)
    uint256 creationDate;          // Timestamp saat aset dibuat
    AssetStatus status;            // Status saat ini
    address currentCustodian;      // Alamat pemegang saat ini
    int256 lastLatitude;           // GPS latitude terakhir (scaled by 1e6)
    int256 lastLongitude;          // GPS longitude terakhir (scaled by 1e6)
    uint256 lastLocationUpdate;    // Timestamp update lokasi terakhir
    string metadataURI;            // IPFS URI untuk metadata off-chain
}
```

**Field Details:**

| Field | Type | Description |
|-------|------|-------------|
| `id` | `uint256` | Token ID unik yang sama dengan NFT ID |
| `serialNumberHash` | `bytes32` | Hash dari nomor seri fisik untuk verifikasi tanpa membeberkan format internal |
| `isotopeType` | `string` | Jenis isotop radioaktif (contoh: "Co-60", "Cs-137", "Ir-192") |
| `activityLevel` | `uint256` | Tingkat radioaktivitas dalam Becquerel (Bq) atau Curie |
| `creationDate` | `uint256` | Unix timestamp saat aset didaftarkan |
| `status` | `AssetStatus` | Status saat ini dalam siklus hidup |
| `currentCustodian` | `address` | Alamat wallet yang memegang NFT (pemilik saat ini) |
| `lastLatitude` | `int256` | Koordinat GPS latitude (scaled by 1e6, contoh: -6.2088° = -6208800) |
| `lastLongitude` | `int256` | Koordinat GPS longitude (scaled by 1e6) |
| `lastLocationUpdate` | `uint256` | Timestamp saat lokasi terakhir diperbarui |
| `metadataURI` | `string` | URI ke metadata off-chain (biasanya IPFS) yang berisi foto, dokumen, dll |

#### 3. Struct: `PendingTransfer`

```solidity
struct PendingTransfer {
    address from;       // Alamat pengirim
    address to;         // Alamat penerima
    uint256 timestamp; // Waktu transfer dimulai
    bool exists;        // Flag untuk menandai apakah transfer pending
}
```

Digunakan untuk menyimpan informasi transfer yang sedang menunggu konfirmasi (Digital Handshake Step 1).

#### 4. Events

Interface mendefinisikan 5 events utama:

```solidity
event AssetRegistered(uint256 indexed tokenId, address indexed creator, string isotopeType, uint256 activityLevel);
event TransferInitiated(uint256 indexed tokenId, address indexed from, address indexed to, uint256 timestamp);
event TransferConfirmed(uint256 indexed tokenId, address indexed from, address indexed to, int256 latitude, int256 longitude, uint256 timestamp);
event StatusUpdated(uint256 indexed tokenId, AssetStatus oldStatus, AssetStatus newStatus, address indexed updatedBy, uint256 timestamp);
event LocationUpdated(uint256 indexed tokenId, int256 latitude, int256 longitude, address indexed updatedBy, uint256 timestamp);
event ActivityLevelUpdated(uint256 indexed tokenId, uint256 oldActivityLevel, uint256 newActivityLevel, address indexed updatedBy, uint256 timestamp);
```

---

## Main Contract

### `RadioactiveAssetTracker.sol`

Contract utama yang mengimplementasikan semua fitur tracking.

#### Inheritance Chain

```solidity
contract RadioactiveAssetTracker is
    ERC721,                      // Standard NFT
    ERC721URIStorage,            // Extension untuk URI metadata
    AccessControl,               // Role-based access control
    ReentrancyGuard,             // Proteksi reentrancy
    IRadioactiveAssetTracker      // Custom interface
```

#### Role Definitions

```solidity
bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
bytes32 public constant REGULATOR_ROLE = keccak256("REGULATOR_ROLE");
bytes32 public constant REGISTERED_FACILITY_ROLE = keccak256("REGISTERED_FACILITY_ROLE");
```

**Role Permissions:**

| Role | Permissions |
|------|-------------|
| `ADMIN_ROLE` | Full control, dapat grant/revoke roles, dispose assets |
| `REGULATOR_ROLE` | Dapat update status/location semua aset, dispose assets, audit |
| `REGISTERED_FACILITY_ROLE` | Dapat register assets, initiate/confirm transfers, update own assets |

#### State Variables

```solidity
uint256 private _nextTokenId;                              // Auto-increment token ID
mapping(uint256 => RadioactiveAsset) private _assets;      // Storage semua aset
mapping(uint256 => PendingTransfer) private _pendingTransfers; // Transfer pending
```

#### GPS Validation Constants

```solidity
int256 private constant MIN_LATITUDE = -90000000;   // -90.0°
int256 private constant MAX_LATITUDE = 90000000;    // 90.0°
int256 private constant MIN_LONGITUDE = -180000000; // -180.0°
int256 private constant MAX_LONGITUDE = 180000000;  // 180.0°
```

---

## Fitur Utama

### 1. Asset Registration (`registerAsset`)

**Function Signature:**
```solidity
function registerAsset(
    address to,
    bytes32 serialNumberHash,
    string calldata isotopeType,
    uint256 activityLevel,
    string calldata metadataURI
) external onlyRole(REGISTERED_FACILITY_ROLE) returns (uint256 tokenId)
```

**Alur Kerja:**
1. ✅ Validasi: Hanya `REGISTERED_FACILITY_ROLE` yang bisa register
2. ✅ Validasi input: recipient valid, activity level > 0, isotope type tidak kosong
3. ✅ Generate token ID: Auto-increment dari `_nextTokenId`
4. ✅ Buat struct `RadioactiveAsset` dengan status `REGISTERED`
5. ✅ Mint NFT ke address `to` menggunakan `_safeMint()`
6. ✅ Set token URI untuk metadata
7. ✅ Emit event `AssetRegistered`

**Use Case:**
Importir/produsen mendaftarkan bahan radioaktif baru ke dalam sistem.

**Example:**
```solidity
uint256 tokenId = tracker.registerAsset(
    facility1,                          // Penerima token
    keccak256("SERIAL-12345"),          // Hash nomor seri fisik
    "Co-60",                            // Jenis isotop
    1000000,                            // 1 MBq
    "ipfs://QmTest123"                  // Metadata URI
);
```

### 2. Two-Step Transfer (Digital Handshake)

#### Step 1: `initiateTransfer`

**Function Signature:**
```solidity
function initiateTransfer(uint256 tokenId, address to) external
```

**Alur Kerja:**
1. ✅ Validasi: Aset ada, caller adalah owner, recipient valid
2. ✅ Cek: Aset tidak `DISPOSED`, tidak ada transfer pending
3. ✅ Cek: Recipient memiliki `REGISTERED_FACILITY_ROLE` atau `ADMIN_ROLE`
4. ✅ Buat `PendingTransfer` dan simpan di mapping
5. ✅ Update status aset menjadi `IN_TRANSIT`
6. ✅ Emit events: `TransferInitiated`, `StatusUpdated`

**Penting:**
- Transfer tidak langsung terjadi, perlu konfirmasi penerima
- Status otomatis berubah menjadi `IN_TRANSIT`

#### Step 2: `confirmTransfer`

**Function Signature:**
```solidity
function confirmTransfer(
    uint256 tokenId,
    int256 latitude,
    int256 longitude
) external nonReentrant
```

**Alur Kerja:**
1. ✅ Validasi: Aset ada, ada transfer pending, caller adalah penerima
2. ✅ Validasi: Status aset adalah `IN_TRANSIT`
3. ✅ Validasi koordinat GPS (latitude: -90° to 90°, longitude: -180° to 180°)
4. ✅ Hapus `PendingTransfer` dari mapping
5. ✅ Update data aset: custodian, lokasi, timestamp, status → `ACTIVE_USE`
6. ✅ Transfer NFT ownership menggunakan `_transfer()`
7. ✅ Emit events: `TransferConfirmed`, `StatusUpdated`, `LocationUpdated`

**Penting:**
- Menggunakan `nonReentrant` modifier untuk proteksi
- Koordinat GPS wajib saat konfirmasi (bukti lokasi penerimaan)

**Example:**
```solidity
// Penerima scan QR code dan konfirmasi
tracker.confirmTransfer(
    tokenId,
    -6208800,   // Latitude Jakarta: -6.2088° (scaled by 1e6)
    106845600   // Longitude Jakarta: 106.8456° (scaled by 1e6)
);
```

### 3. Status Management (`updateStatus`)

**Function Signature:**
```solidity
function updateStatus(uint256 tokenId, AssetStatus newStatus) external
```

**Validasi:**
- Caller harus owner atau regulator
- Transisi status harus valid (state machine)
- Status `WASTE` tidak bisa via fungsi ini (gunakan `declareWaste`)
- Status `DISPOSED` bisa oleh owner (pengelola limbah) atau regulator/admin

**State Machine Transitions:**

```
REGISTERED → IN_TRANSIT ✓
REGISTERED → ACTIVE_USE ✓
IN_TRANSIT → ACTIVE_USE ✓ (via confirmTransfer)
ACTIVE_USE → WASTE ✓ (via declareWaste)
ACTIVE_USE → IN_TRANSIT ✓
WASTE → DISPOSED ✓ (owner/regulator)
WASTE → IN_TRANSIT ✓
DISPOSED → (terminal, tidak bisa transisi)
```

**Example:**
```solidity
// Fasilitas menandai bahan sudah habis pakai
tracker.updateStatus(tokenId, AssetStatus.WASTE);

// Regulator menandai limbah sudah dibuang
tracker.updateStatus(tokenId, AssetStatus.DISPOSED);
```

### 4. Location Tracking (`updateLocation`)

**Function Signature:**
```solidity
function updateLocation(
    uint256 tokenId,
    int256 latitude,
    int256 longitude
) external
```

**Validasi:**
- Caller harus owner atau regulator
- Koordinat GPS harus dalam rentang valid

**Use Case:**
- Update lokasi saat scan QR code
- Regulator update lokasi saat audit

**Example:**
```solidity
tracker.updateLocation(
    tokenId,
    -6208800,   // Jakarta latitude
    106845600   // Jakarta longitude
);
```

### 5. Cancel Transfer (`cancelTransfer`)

**Function Signature:**
```solidity
function cancelTransfer(uint256 tokenId) external
```

**Validasi:**
- Caller harus pengirim atau admin
- Harus ada transfer pending

**Use Case:**
Membatalkan transfer yang sudah di-initiate jika ada masalah.

---

## Security Features

### 1. Access Control
- ✅ Role-based permissions menggunakan OpenZeppelin `AccessControl`
- ✅ Hanya registered facilities yang bisa register assets
- ✅ Hanya regulator yang bisa dispose assets
- ✅ Owner atau regulator bisa update status/location

### 2. Reentrancy Protection
- ✅ `nonReentrant` modifier pada `confirmTransfer()`
- ✅ Mencegah reentrancy attacks

### 3. Input Validation
- ✅ Validasi semua input (address, coordinates, activity level)
- ✅ GPS coordinates validation (latitude: -90° to 90°, longitude: -180° to 180°)
- ✅ Activity level must be positive
- ✅ Isotope type must not be empty

### 4. State Machine Validation
- ✅ Validasi transisi status untuk mencegah status yang tidak valid
- ✅ Terminal state (`DISPOSED`) tidak bisa diubah lagi

### 5. Ownership Checks
- ✅ Verifikasi ownership sebelum operasi kritis
- ✅ Transfer hanya bisa dilakukan oleh owner

---

## Usage Examples

### Complete Workflow Example

```solidity
// 1. Importir mendaftarkan bahan radioaktif baru
uint256 tokenId = tracker.registerAsset(
    importirAddress,
    keccak256("SERIAL-001"),
    "Co-60",
    1000000,
    "ipfs://QmMetadata123"
);

// 2. Importir mengirim ke Rumah Sakit
tracker.initiateTransfer(tokenId, hospitalAddress);

// 3. Rumah Sakit menerima dan konfirmasi
tracker.confirmTransfer(
    tokenId,
    -6208800,   // Jakarta
    106845600
);

// 4. Rumah Sakit menggunakan bahan hingga habis
tracker.updateStatus(tokenId, AssetStatus.ACTIVE_USE);
// ... setelah habis ...
tracker.declareWaste(tokenId, 500000); // Input sisa radiasi

// 5. Pengelola limbah mengambil
tracker.initiateTransfer(tokenId, wasteManagerAddress);
tracker.confirmTransfer(
    tokenId,
    -6820000,   // Bandung
    107620000
);

// 6. Regulator menandai sudah dibuang
tracker.updateStatus(tokenId, AssetStatus.DISPOSED);
```

---

## State Machine

Diagram state machine untuk status transitions:

```
┌─────────────┐
│ REGISTERED  │ ──────┐
└──────┬──────┘        │
       │               │
       │               ▼
       │         ┌─────────────┐
       │         │ IN_TRANSIT  │
       │         └──────┬──────┘
       │                │
       │                │ (confirmTransfer)
       │                ▼
       │         ┌─────────────┐
       └────────▶│ ACTIVE_USE  │
                 └──────┬──────┘
                        │
                        │ (habis pakai)
                        ▼
                 ┌─────────────┐
                 │    WASTE    │
                 └──────┬──────┘
                        │
                        │ (regulator only)
                        ▼
                 ┌─────────────┐
                 │   DISPOSED  │ (TERMINAL)
                 └─────────────┘
```

**Valid Transitions:**
- `REGISTERED` → `IN_TRANSIT` ✓
- `REGISTERED` → `ACTIVE_USE` ✓
- `IN_TRANSIT` → `ACTIVE_USE` ✓ (via `confirmTransfer`)
- `ACTIVE_USE` → `WASTE` ✓
- `ACTIVE_USE` → `IN_TRANSIT` ✓
- `WASTE` → `DISPOSED` ✓ (regulator only)
- `WASTE` → `IN_TRANSIT` ✓
- `DISPOSED` → (terminal, no transitions)

---

## Events

### 1. `AssetRegistered`
```solidity
event AssetRegistered(
    uint256 indexed tokenId,
    address indexed creator,
    string isotopeType,
    uint256 activityLevel
);
```
**Emitted when:** Aset baru didaftarkan ke sistem.

### 2. `TransferInitiated`
```solidity
event TransferInitiated(
    uint256 indexed tokenId,
    address indexed from,
    address indexed to,
    uint256 timestamp
);
```
**Emitted when:** Transfer dimulai (Digital Handshake Step 1).

### 3. `TransferConfirmed`
```solidity
event TransferConfirmed(
    uint256 indexed tokenId,
    address indexed from,
    address indexed to,
    int256 latitude,
    int256 longitude,
    uint256 timestamp
);
```
**Emitted when:** Transfer dikonfirmasi oleh penerima (Step 2).

### 4. `StatusUpdated`
```solidity
event StatusUpdated(
    uint256 indexed tokenId,
    AssetStatus oldStatus,
    AssetStatus newStatus,
    address indexed updatedBy,
    uint256 timestamp
);
```
**Emitted when:** Status aset berubah.

### 5. `LocationUpdated`
```solidity
event LocationUpdated(
    uint256 indexed tokenId,
    int256 latitude,
    int256 longitude,
    address indexed updatedBy,
    uint256 timestamp
);
```
**Emitted when:** Lokasi GPS aset diperbarui.

### 6. `ActivityLevelUpdated`
```solidity
event ActivityLevelUpdated(
    uint256 indexed tokenId,
    uint256 oldActivityLevel,
    uint256 newActivityLevel,
    address indexed updatedBy,
    uint256 timestamp
);
```
**Emitted when:** Aset dideklarasikan sebagai limbah dengan update level radiasi baru.

---

## API Reference

### Public Functions

#### `registerAsset`
```solidity
function registerAsset(
    address to,
    bytes32 serialNumberHash,
    string calldata isotopeType,
    uint256 activityLevel,
    string calldata metadataURI
) external onlyRole(REGISTERED_FACILITY_ROLE) returns (uint256 tokenId)
```
- **Access:** `REGISTERED_FACILITY_ROLE` only
- **Returns:** Token ID dari aset yang baru dibuat

#### `initiateTransfer`
```solidity
function initiateTransfer(uint256 tokenId, address to) external
```
- **Access:** Owner only
- **Effects:** Membuat pending transfer, update status ke `IN_TRANSIT`

#### `confirmTransfer`
```solidity
function confirmTransfer(
    uint256 tokenId,
    int256 latitude,
    int256 longitude
) external nonReentrant
```
- **Access:** Penerima yang ditentukan di pending transfer
- **Effects:** Transfer NFT, update lokasi, update status ke `ACTIVE_USE`

#### `declareWaste`
```solidity
function declareWaste(uint256 tokenId, uint256 newActivityLevel) external
```
- **Access:** Owner only
- **Effects:** Ubah status ke `WASTE`, update activity level

#### `updateStatus`
```solidity
function updateStatus(uint256 tokenId, AssetStatus newStatus) external
```
- **Access:** Owner atau `REGULATOR_ROLE`
- **Effects:** Update status aset (dengan validasi state machine)

#### `updateLocation`
```solidity
function updateLocation(
    uint256 tokenId,
    int256 latitude,
    int256 longitude
) external
```
- **Access:** Owner atau `REGULATOR_ROLE`
- **Effects:** Update koordinat GPS aset

#### `cancelTransfer`
```solidity
function cancelTransfer(uint256 tokenId) external
```
- **Access:** Pengirim atau `ADMIN_ROLE`
- **Effects:** Membatalkan pending transfer

### View Functions

#### `getAsset`
```solidity
function getAsset(uint256 tokenId) external view returns (RadioactiveAsset memory)
```
- **Returns:** Struct lengkap data aset

#### `getPendingTransfer`
```solidity
function getPendingTransfer(uint256 tokenId) external view returns (PendingTransfer memory)
```
- **Returns:** Struct pending transfer (jika ada)

#### `assetExists`
```solidity
function assetExists(uint256 tokenId) external view returns (bool)
```
- **Returns:** `true` jika aset ada, `false` jika tidak

### ERC721 Standard Functions

Contract juga mengimplementasikan semua fungsi standard ERC721:
- `ownerOf(uint256 tokenId)`: Get owner address
- `balanceOf(address owner)`: Get balance
- `tokenURI(uint256 tokenId)`: Get metadata URI
- `approve(address to, uint256 tokenId)`: Approve transfer
- `transferFrom(address from, address to, uint256 tokenId)`: Transfer (dibatasi)

---

## Best Practices

### 1. GPS Coordinates Format
Koordinat GPS disimpan sebagai `int256` yang di-scale oleh 1e6:
- Latitude: -6.2088° → -6208800
- Longitude: 106.8456° → 106845600

**Conversion:**
```solidity
int256 latitude = -6.2088 * 1e6;  // -6208800
int256 longitude = 106.8456 * 1e6; // 106845600
```

### 2. Serial Number Hash
Selalu hash nomor seri fisik sebelum menyimpan:
```solidity
bytes32 serialHash = keccak256("SERIAL-12345");
```

### 3. Metadata URI
Gunakan IPFS untuk metadata off-chain:
```solidity
string memory metadataURI = "ipfs://QmYourHashHere";
```

### 4. Error Handling
Selalu cek return values dan handle errors:
```solidity
require(tracker.assetExists(tokenId), "Asset does not exist");
```

---

## Gas Optimization

### Tips untuk Mengurangi Gas Costs:

1. **Use `calldata` instead of `memory`** untuk string parameters (sudah diimplementasikan)
2. **Batch operations** jika memungkinkan
3. **Use events** untuk off-chain indexing daripada storage queries
4. **Minimize storage writes** - hanya update saat diperlukan

---

## Testing

Contract telah diuji dengan 24 test cases yang mencakup:
- ✅ Asset registration
- ✅ Transfer flow (initiate, confirm, cancel)
- ✅ Status updates dengan validasi state machine
- ✅ Location updates
- ✅ Access control
- ✅ Edge cases dan error handling

Jalankan tests:
```bash
forge test --match-contract RadioactiveAssetTrackerTest
```

---

## Deployment

Lihat `DEPLOYMENT.md` untuk panduan lengkap deployment ke testnet.

**Quick Deploy:**
```bash
forge script script/DeployRadioactiveAssetTracker.s.sol:DeployRadioactiveAssetTracker \
  --rpc-url https://rpc.sepolia-api.lisk.com \
  --broadcast \
  -vvvv
```

---

## License

MIT License

---

## Support

Untuk pertanyaan atau issues, silakan buka issue di repository atau hubungi tim development.

