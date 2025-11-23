// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IRadioactiveAssetTracker
 * @notice Interface for Radioactive Asset Tracking System
 * @dev Defines the core functionality for tracking radioactive materials and nuclear waste
 */
interface IRadioactiveAssetTracker {
    /**
     * @notice Asset status enumeration
     */
    enum AssetStatus {
        REGISTERED,    // Asset baru didaftarkan
        IN_TRANSIT,    // Asset sedang dalam perjalanan
        ACTIVE_USE,    // Asset sedang digunakan aktif
        WASTE,         // Asset sudah menjadi limbah
        DISPOSED       // Asset sudah dibuang/disimpan permanen
    }

    /**
     * @notice Structure to store radioactive asset data
     */
    struct RadioactiveAsset {
        uint256 id;                    // Unique token ID
        bytes32 serialNumberHash;      // Hash of physical serial number
        string isotopeType;            // Type of isotope (e.g., "Co-60", "Cs-137")
        uint256 activityLevel;          // Radioactivity level in Becquerel (Bq)
        uint256 creationDate;          // Timestamp when asset was created
        AssetStatus status;            // Current status of the asset
        address currentCustodian;      // Current owner/custodian address
        int256 lastLatitude;           // Last known GPS latitude (scaled by 1e6)
        int256 lastLongitude;          // Last known GPS longitude (scaled by 1e6)
        uint256 lastLocationUpdate;    // Timestamp of last location update
        string metadataURI;            // IPFS URI for off-chain metadata
    }

    /**
     * @notice Structure for pending transfers
     */
    struct PendingTransfer {
        address from;
        address to;
        uint256 timestamp;
        bool exists;
    }

    /**
     * @notice Emitted when a new asset is registered
     */
    event AssetRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string isotopeType,
        uint256 activityLevel
    );

    /**
     * @notice Emitted when a transfer is initiated
     */
    event TransferInitiated(
        uint256 indexed tokenId,
        address indexed from,
        address indexed to,
        uint256 timestamp
    );

    /**
     * @notice Emitted when a transfer is confirmed
     */
    event TransferConfirmed(
        uint256 indexed tokenId,
        address indexed from,
        address indexed to,
        int256 latitude,
        int256 longitude,
        uint256 timestamp
    );

    /**
     * @notice Emitted when asset status is updated
     */
    event StatusUpdated(
        uint256 indexed tokenId,
        AssetStatus oldStatus,
        AssetStatus newStatus,
        address indexed updatedBy,
        uint256 timestamp
    );

    /**
     * @notice Emitted when asset activity level is updated
     */
    event ActivityLevelUpdated(
        uint256 indexed tokenId,
        uint256 oldActivityLevel,
        uint256 newActivityLevel,
        address indexed updatedBy,
        uint256 timestamp
    );

    /**
     * @notice Emitted when asset location is updated
     */
    event LocationUpdated(
        uint256 indexed tokenId,
        int256 latitude,
        int256 longitude,
        address indexed updatedBy,
        uint256 timestamp
    );

    /**
     * @notice Register a new radioactive asset
     * @param to Address to receive the asset token
     * @param serialNumberHash Hash of the physical serial number
     * @param isotopeType Type of isotope
     * @param activityLevel Radioactivity level in Becquerel
     * @param metadataURI IPFS URI for metadata
     * @return tokenId The ID of the newly created asset
     */
    function registerAsset(
        address to,
        bytes32 serialNumberHash,
        string calldata isotopeType,
        uint256 activityLevel,
        string calldata metadataURI
    ) external returns (uint256 tokenId);

    /**
     * @notice Initiate a transfer to another address
     * @param tokenId The ID of the asset to transfer
     * @param to The address to transfer to
     */
    function initiateTransfer(uint256 tokenId, address to) external;

    /**
     * @notice Confirm receipt of a transferred asset
     * @param tokenId The ID of the asset being received
     * @param latitude GPS latitude (scaled by 1e6)
     * @param longitude GPS longitude (scaled by 1e6)
     */
    function confirmTransfer(
        uint256 tokenId,
        int256 latitude,
        int256 longitude
    ) external;

    /**
     * @notice Update the status of an asset
     * @param tokenId The ID of the asset
     * @param newStatus The new status to set
     */
    function updateStatus(uint256 tokenId, AssetStatus newStatus) external;

    /**
     * @notice Declare an asset as waste and update its activity level
     * @param tokenId The ID of the asset
     * @param newActivityLevel The new radioactivity level in Becquerel
     */
    function declareWaste(uint256 tokenId, uint256 newActivityLevel) external;

    /**
     * @notice Update the location of an asset
     * @param tokenId The ID of the asset
     * @param latitude GPS latitude (scaled by 1e6)
     * @param longitude GPS longitude (scaled by 1e6)
     */
    function updateLocation(
        uint256 tokenId,
        int256 latitude,
        int256 longitude
    ) external;

    /**
     * @notice Get asset information
     * @param tokenId The ID of the asset
     * @return asset The asset data structure
     */
    function getAsset(uint256 tokenId) external view returns (RadioactiveAsset memory asset);

    /**
     * @notice Get pending transfer information
     * @param tokenId The ID of the asset
     * @return transfer The pending transfer data
     */
    function getPendingTransfer(uint256 tokenId) external view returns (PendingTransfer memory transfer);

    /**
     * @notice Check if an asset exists
     * @param tokenId The ID of the asset
     * @return exists True if asset exists
     */
    function assetExists(uint256 tokenId) external view returns (bool exists);
}




