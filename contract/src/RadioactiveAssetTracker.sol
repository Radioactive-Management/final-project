// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./interfaces/IRadioactiveAssetTracker.sol";

/**
 * @title RadioactiveAssetTracker
 * @notice Smart contract for tracking radioactive materials and nuclear waste using blockchain
 * @dev Implements ERC721 NFT standard for representing radioactive assets as RWA (Real World Assets)
 * 
 * This contract enables:
 * - Registration of new radioactive assets
 * - Two-step transfer mechanism (Digital Handshake)
 * - Status management with state machine validation
 * - GPS location tracking
 * - Chain of custody tracking for regulatory compliance
 */
contract RadioactiveAssetTracker is
    ERC721,
    ERC721URIStorage,
    AccessControl,
    ReentrancyGuard,
    IRadioactiveAssetTracker
{
    // Role definitions
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant REGULATOR_ROLE = keccak256("REGULATOR_ROLE");
    bytes32 public constant REGISTERED_FACILITY_ROLE = keccak256("REGISTERED_FACILITY_ROLE");

    // State variables
    uint256 private _nextTokenId;
    mapping(uint256 => RadioactiveAsset) private _assets;
    mapping(uint256 => PendingTransfer) private _pendingTransfers;

    // Constants for validation
    int256 private constant MIN_LATITUDE = -90000000;  // -90.000000 degrees (scaled by 1e6)
    int256 private constant MAX_LATITUDE = 90000000;   // 90.000000 degrees (scaled by 1e6)
    int256 private constant MIN_LONGITUDE = -180000000; // -180.000000 degrees (scaled by 1e6)
    int256 private constant MAX_LONGITUDE = 180000000;  // 180.000000 degrees (scaled by 1e6)

    /**
     * @notice Constructor
     * @param name Token name
     * @param symbol Token symbol
     * @param admin Address to grant admin role
     */
    constructor(
        string memory name,
        string memory symbol,
        address admin
    ) ERC721(name, symbol) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ADMIN_ROLE, admin);
        _nextTokenId = 1;
    }

    /**
     * @notice Register a new radioactive asset
     * @param to Address to receive the asset token
     * @param serialNumberHash Hash of the physical serial number
     * @param isotopeType Type of isotope (e.g., "Co-60", "Cs-137")
     * @param activityLevel Radioactivity level in Becquerel (Bq)
     * @param metadataURI IPFS URI for metadata
     * @return tokenId The ID of the newly created asset
     */
    function registerAsset(
        address to,
        bytes32 serialNumberHash,
        string calldata isotopeType,
        uint256 activityLevel,
        string calldata metadataURI
    ) external onlyRole(REGISTERED_FACILITY_ROLE) returns (uint256 tokenId) {
        require(to != address(0), "RadioactiveAssetTracker: invalid recipient");
        require(activityLevel > 0, "RadioactiveAssetTracker: activity level must be positive");
        require(bytes(isotopeType).length > 0, "RadioactiveAssetTracker: isotope type required");

        tokenId = _nextTokenId++;
        
        // Create asset data structure
        _assets[tokenId] = RadioactiveAsset({
            id: tokenId,
            serialNumberHash: serialNumberHash,
            isotopeType: isotopeType,
            activityLevel: activityLevel,
            creationDate: block.timestamp,
            status: AssetStatus.REGISTERED,
            currentCustodian: to,
            lastLatitude: 0,
            lastLongitude: 0,
            lastLocationUpdate: block.timestamp,
            metadataURI: metadataURI
        });

        // Mint NFT
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, metadataURI);

        emit AssetRegistered(tokenId, msg.sender, isotopeType, activityLevel);
        
        return tokenId;
    }

    /**
     * @notice Initiate a transfer to another address (Step 1 of Digital Handshake)
     * @param tokenId The ID of the asset to transfer
     * @param to The address to transfer to
     */
    function initiateTransfer(uint256 tokenId, address to) external {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        require(ownerOf(tokenId) == msg.sender, "RadioactiveAssetTracker: not asset owner");
        require(to != address(0), "RadioactiveAssetTracker: invalid recipient");
        require(to != msg.sender, "RadioactiveAssetTracker: cannot transfer to self");
        require(
            _assets[tokenId].status != AssetStatus.DISPOSED,
            "RadioactiveAssetTracker: cannot transfer disposed asset"
        );
        require(
            !_pendingTransfers[tokenId].exists,
            "RadioactiveAssetTracker: transfer already pending"
        );

        // Check if recipient has REGISTERED_FACILITY_ROLE
        require(
            hasRole(REGISTERED_FACILITY_ROLE, to) || hasRole(ADMIN_ROLE, to),
            "RadioactiveAssetTracker: recipient must be registered facility"
        );

        _pendingTransfers[tokenId] = PendingTransfer({
            from: msg.sender,
            to: to,
            timestamp: block.timestamp,
            exists: true
        });

        // Update status to IN_TRANSIT
        AssetStatus oldStatus = _assets[tokenId].status;
        _assets[tokenId].status = AssetStatus.IN_TRANSIT;

        emit TransferInitiated(tokenId, msg.sender, to, block.timestamp);
        emit StatusUpdated(tokenId, oldStatus, AssetStatus.IN_TRANSIT, msg.sender, block.timestamp);
    }

    /**
     * @notice Confirm receipt of a transferred asset (Step 2 of Digital Handshake)
     * @param tokenId The ID of the asset being received
     * @param latitude GPS latitude (scaled by 1e6, e.g., -6.2088 degrees = -6208800)
     * @param longitude GPS longitude (scaled by 1e6, e.g., 106.8456 degrees = 106845600)
     */
    function confirmTransfer(
        uint256 tokenId,
        int256 latitude,
        int256 longitude
    ) external nonReentrant {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        
        PendingTransfer memory pending = _pendingTransfers[tokenId];
        require(pending.exists, "RadioactiveAssetTracker: no pending transfer");
        require(pending.to == msg.sender, "RadioactiveAssetTracker: not authorized to confirm");
        require(
            _assets[tokenId].status == AssetStatus.IN_TRANSIT,
            "RadioactiveAssetTracker: asset not in transit"
        );

        // Validate GPS coordinates
        require(
            latitude >= MIN_LATITUDE && latitude <= MAX_LATITUDE,
            "RadioactiveAssetTracker: invalid latitude"
        );
        require(
            longitude >= MIN_LONGITUDE && longitude <= MAX_LONGITUDE,
            "RadioactiveAssetTracker: invalid longitude"
        );

        address from = pending.from;
        address to = pending.to;

        // Clear pending transfer
        delete _pendingTransfers[tokenId];

        // Update asset data
        _assets[tokenId].currentCustodian = to;
        _assets[tokenId].lastLatitude = latitude;
        _assets[tokenId].lastLongitude = longitude;
        _assets[tokenId].lastLocationUpdate = block.timestamp;
        _assets[tokenId].status = AssetStatus.ACTIVE_USE;

        // Transfer NFT ownership
        _transfer(from, to, tokenId);

        emit TransferConfirmed(tokenId, from, to, latitude, longitude, block.timestamp);
        emit StatusUpdated(
            tokenId,
            AssetStatus.IN_TRANSIT,
            AssetStatus.ACTIVE_USE,
            msg.sender,
            block.timestamp
        );
        emit LocationUpdated(tokenId, latitude, longitude, msg.sender, block.timestamp);
    }

    /**
     * @notice Declare an asset as waste and update its activity level
     * @param tokenId The ID of the asset
     * @param newActivityLevel The new radioactivity level in Becquerel
     */
    function declareWaste(uint256 tokenId, uint256 newActivityLevel) external {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        require(ownerOf(tokenId) == msg.sender, "RadioactiveAssetTracker: not asset owner");
        
        AssetStatus oldStatus = _assets[tokenId].status;
        require(
            oldStatus == AssetStatus.ACTIVE_USE, 
            "RadioactiveAssetTracker: can only mark active assets as waste"
        );
        
        _assets[tokenId].status = AssetStatus.WASTE;
        uint256 oldActivity = _assets[tokenId].activityLevel;
        _assets[tokenId].activityLevel = newActivityLevel;
        
        emit StatusUpdated(tokenId, oldStatus, AssetStatus.WASTE, msg.sender, block.timestamp);
        emit ActivityLevelUpdated(tokenId, oldActivity, newActivityLevel, msg.sender, block.timestamp);
    }

    /**
     * @notice Update the status of an asset
     * @param tokenId The ID of the asset
     * @param newStatus The new status to set
     */
    function updateStatus(uint256 tokenId, AssetStatus newStatus) external {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        require(
            ownerOf(tokenId) == msg.sender || hasRole(REGULATOR_ROLE, msg.sender),
            "RadioactiveAssetTracker: not authorized"
        );

        AssetStatus oldStatus = _assets[tokenId].status;

        // State machine validation
        require(
            _isValidStatusTransition(oldStatus, newStatus),
            "RadioactiveAssetTracker: invalid status transition"
        );

        // Special validation for WASTE status
        if (newStatus == AssetStatus.WASTE) {
            revert("RadioactiveAssetTracker: use declareWaste instead");
        }

        // DISPOSED status can be set by owner (waste manager) or regulator/admin
        if (newStatus == AssetStatus.DISPOSED) {
            require(
                oldStatus == AssetStatus.WASTE,
                "RadioactiveAssetTracker: can only dispose waste assets"
            );
            // Access control is handled by the general check (owner or regulator) at start of function
        }

        _assets[tokenId].status = newStatus;

        emit StatusUpdated(tokenId, oldStatus, newStatus, msg.sender, block.timestamp);
    }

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
    ) external {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        require(
            ownerOf(tokenId) == msg.sender || hasRole(REGULATOR_ROLE, msg.sender),
            "RadioactiveAssetTracker: not authorized"
        );

        // Validate GPS coordinates
        require(
            latitude >= MIN_LATITUDE && latitude <= MAX_LATITUDE,
            "RadioactiveAssetTracker: invalid latitude"
        );
        require(
            longitude >= MIN_LONGITUDE && longitude <= MAX_LONGITUDE,
            "RadioactiveAssetTracker: invalid longitude"
        );

        _assets[tokenId].lastLatitude = latitude;
        _assets[tokenId].lastLongitude = longitude;
        _assets[tokenId].lastLocationUpdate = block.timestamp;

        emit LocationUpdated(tokenId, latitude, longitude, msg.sender, block.timestamp);
    }

    /**
     * @notice Get asset information
     * @param tokenId The ID of the asset
     * @return asset The asset data structure
     */
    function getAsset(uint256 tokenId) external view returns (RadioactiveAsset memory) {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        return _assets[tokenId];
    }

    /**
     * @notice Get pending transfer information
     * @param tokenId The ID of the asset
     * @return transfer The pending transfer data
     */
    function getPendingTransfer(uint256 tokenId) external view returns (PendingTransfer memory) {
        return _pendingTransfers[tokenId];
    }

    /**
     * @notice Check if an asset exists
     * @param tokenId The ID of the asset
     * @return exists True if asset exists
     */
    function assetExists(uint256 tokenId) external view returns (bool) {
        return _assetExists(tokenId);
    }

    /**
     * @dev Internal function to check if asset exists
     */
    function _assetExists(uint256 tokenId) internal view returns (bool) {
        try this.ownerOf(tokenId) returns (address) {
            return true;
        } catch {
            return false;
        }
    }

    /**
     * @notice Cancel a pending transfer (only by initiator or admin)
     * @param tokenId The ID of the asset
     */
    function cancelTransfer(uint256 tokenId) external {
        require(_assetExists(tokenId), "RadioactiveAssetTracker: asset does not exist");
        
        PendingTransfer memory pending = _pendingTransfers[tokenId];
        require(pending.exists, "RadioactiveAssetTracker: no pending transfer");
        require(
            pending.from == msg.sender || hasRole(ADMIN_ROLE, msg.sender),
            "RadioactiveAssetTracker: not authorized to cancel"
        );

        // Revert status back to previous state (ACTIVE_USE or REGISTERED)
        AssetStatus oldStatus = _assets[tokenId].status;
        _assets[tokenId].status = oldStatus == AssetStatus.IN_TRANSIT 
            ? AssetStatus.ACTIVE_USE 
            : AssetStatus.REGISTERED;

        delete _pendingTransfers[tokenId];

        emit StatusUpdated(tokenId, AssetStatus.IN_TRANSIT, _assets[tokenId].status, msg.sender, block.timestamp);
    }

    /**
     * @notice Check if status transition is valid
     * @param fromStatus Current status
     * @param toStatus Target status
     * @return valid True if transition is valid
     */
    function _isValidStatusTransition(
        AssetStatus fromStatus,
        AssetStatus toStatus
    ) internal pure returns (bool) {
        // Same status is invalid
        if (fromStatus == toStatus) {
            return false;
        }

        // Valid transitions:
        // REGISTERED -> IN_TRANSIT, ACTIVE_USE
        // IN_TRANSIT -> ACTIVE_USE (via confirmTransfer)
        // ACTIVE_USE -> WASTE, IN_TRANSIT
        // WASTE -> DISPOSED (only by regulator)
        // DISPOSED -> (terminal state, no transitions allowed)

        if (fromStatus == AssetStatus.REGISTERED) {
            return toStatus == AssetStatus.IN_TRANSIT || toStatus == AssetStatus.ACTIVE_USE;
        }

        if (fromStatus == AssetStatus.IN_TRANSIT) {
            return toStatus == AssetStatus.ACTIVE_USE;
        }

        if (fromStatus == AssetStatus.ACTIVE_USE) {
            return toStatus == AssetStatus.WASTE || toStatus == AssetStatus.IN_TRANSIT;
        }

        if (fromStatus == AssetStatus.WASTE) {
            return toStatus == AssetStatus.DISPOSED || toStatus == AssetStatus.IN_TRANSIT;
        }

        // DISPOSED is terminal
        return false;
    }

    // Override required functions from ERC721 and ERC721URIStorage

    /**
     * @dev See {IERC165-supportsInterface}
     */
    function supportsInterface(
        bytes4 interfaceId
    ) public view virtual override(ERC721, ERC721URIStorage, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    /**
     * @dev See {ERC721-_update}
     */
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal virtual override(ERC721) returns (address) {
        return super._update(to, tokenId, auth);
    }

    /**
     * @dev See {ERC721URIStorage-tokenURI}
     */
    function tokenURI(
        uint256 tokenId
    ) public view virtual override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }
}

