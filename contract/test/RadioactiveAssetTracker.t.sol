// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {RadioactiveAssetTracker} from "../src/RadioactiveAssetTracker.sol";
import {IRadioactiveAssetTracker} from "../src/interfaces/IRadioactiveAssetTracker.sol";

contract RadioactiveAssetTrackerTest is Test {
    RadioactiveAssetTracker public tracker;
    
    address public admin;
    address public regulator;
    address public facility1;
    address public facility2;
    address public unauthorized;
    
    bytes32 public constant SERIAL_HASH = keccak256("SERIAL-12345");
    string public constant ISOTOPE_TYPE = "Co-60";
    uint256 public constant ACTIVITY_LEVEL = 1000000; // 1 MBq
    string public constant METADATA_URI = "ipfs://QmTest123";
    
    // GPS coordinates for Jakarta, Indonesia (scaled by 1e6)
    int256 public constant JAKARTA_LAT = -6208800;  // -6.2088 degrees
    int256 public constant JAKARTA_LON = 106845600; // 106.8456 degrees
    
    event AssetRegistered(
        uint256 indexed tokenId,
        address indexed creator,
        string isotopeType,
        uint256 activityLevel
    );
    
    event TransferInitiated(
        uint256 indexed tokenId,
        address indexed from,
        address indexed to,
        uint256 timestamp
    );
    
    event TransferConfirmed(
        uint256 indexed tokenId,
        address indexed from,
        address indexed to,
        int256 latitude,
        int256 longitude,
        uint256 timestamp
    );
    
    event StatusUpdated(
        uint256 indexed tokenId,
        IRadioactiveAssetTracker.AssetStatus oldStatus,
        IRadioactiveAssetTracker.AssetStatus newStatus,
        address indexed updatedBy,
        uint256 timestamp
    );

    event ActivityLevelUpdated(
        uint256 indexed tokenId,
        uint256 oldActivityLevel,
        uint256 newActivityLevel,
        address indexed updatedBy,
        uint256 timestamp
    );
    
    event LocationUpdated(
        uint256 indexed tokenId,
        int256 latitude,
        int256 longitude,
        address indexed updatedBy,
        uint256 timestamp
    );

    function setUp() public {
        admin = address(0x1);
        regulator = address(0x2);
        facility1 = address(0x3);
        facility2 = address(0x4);
        unauthorized = address(0x5);
        
        vm.startPrank(admin);
        tracker = new RadioactiveAssetTracker(
            "Radioactive Asset Tracker",
            "RAT",
            admin
        );
        
        // Setup roles
        tracker.grantRole(tracker.REGULATOR_ROLE(), regulator);
        tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility1);
        tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility2);
        vm.stopPrank();
    }

    // ============ Registration Tests ============

    function test_RegisterAsset_Success() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        assertEq(tokenId, 1);
        assertEq(tracker.ownerOf(tokenId), facility1);
        assertTrue(tracker.assetExists(tokenId));
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(asset.id, tokenId);
        assertEq(asset.serialNumberHash, SERIAL_HASH);
        assertEq(asset.isotopeType, ISOTOPE_TYPE);
        assertEq(asset.activityLevel, ACTIVITY_LEVEL);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.REGISTERED));
        assertEq(asset.currentCustodian, facility1);
    }

    function test_RegisterAsset_OnlyRegisteredFacility() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
    }

    function test_RegisterAsset_InvalidRecipient() public {
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: invalid recipient");
        tracker.registerAsset(
            address(0),
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
    }

    function test_RegisterAsset_InvalidActivityLevel() public {
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: activity level must be positive");
        tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            0,
            METADATA_URI
        );
    }

    function test_RegisterAsset_EmptyIsotopeType() public {
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: isotope type required");
        tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            "",
            ACTIVITY_LEVEL,
            METADATA_URI
        );
    }

    // ============ Transfer Tests ============

    function test_InitiateTransfer_Success() public {
        // Register asset
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // Initiate transfer
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        // Check pending transfer
        IRadioactiveAssetTracker.PendingTransfer memory pending = tracker.getPendingTransfer(tokenId);
        assertTrue(pending.exists);
        assertEq(pending.from, facility1);
        assertEq(pending.to, facility2);
        
        // Check status changed to IN_TRANSIT
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.IN_TRANSIT));
    }

    function test_InitiateTransfer_NotOwner() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(unauthorized);
        vm.expectRevert("RadioactiveAssetTracker: not asset owner");
        tracker.initiateTransfer(tokenId, facility2);
    }

    function test_InitiateTransfer_RecipientNotRegistered() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: recipient must be registered facility");
        tracker.initiateTransfer(tokenId, unauthorized);
    }

    function test_ConfirmTransfer_Success() public {
        // Register and initiate transfer
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        // Confirm transfer
        vm.prank(facility2);
        tracker.confirmTransfer(tokenId, JAKARTA_LAT, JAKARTA_LON);
        
        // Check ownership transferred
        assertEq(tracker.ownerOf(tokenId), facility2);
        
        // Check asset data updated
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(asset.currentCustodian, facility2);
        assertEq(asset.lastLatitude, JAKARTA_LAT);
        assertEq(asset.lastLongitude, JAKARTA_LON);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE));
        
        // Check pending transfer cleared
        IRadioactiveAssetTracker.PendingTransfer memory pending = tracker.getPendingTransfer(tokenId);
        assertFalse(pending.exists);
    }

    function test_ConfirmTransfer_NotAuthorized() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        vm.prank(unauthorized);
        vm.expectRevert("RadioactiveAssetTracker: not authorized to confirm");
        tracker.confirmTransfer(tokenId, JAKARTA_LAT, JAKARTA_LON);
    }

    function test_ConfirmTransfer_InvalidCoordinates() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        // Invalid latitude
        vm.prank(facility2);
        vm.expectRevert("RadioactiveAssetTracker: invalid latitude");
        tracker.confirmTransfer(tokenId, 100000000, JAKARTA_LON);
        
        // Invalid longitude
        vm.prank(facility2);
        vm.expectRevert("RadioactiveAssetTracker: invalid longitude");
        tracker.confirmTransfer(tokenId, JAKARTA_LAT, 200000000);
    }

    function test_CancelTransfer_Success() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        // Cancel transfer
        vm.prank(facility1);
        tracker.cancelTransfer(tokenId);
        
        // Check pending transfer cleared
        IRadioactiveAssetTracker.PendingTransfer memory pending = tracker.getPendingTransfer(tokenId);
        assertFalse(pending.exists);
        
        // Check status reverted
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE));
    }

    function test_CancelTransfer_NotAuthorized() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.initiateTransfer(tokenId, facility2);
        
        vm.prank(unauthorized);
        vm.expectRevert("RadioactiveAssetTracker: not authorized to cancel");
        tracker.cancelTransfer(tokenId);
    }

    // ============ Status Update Tests ============

    function test_UpdateStatus_ToWaste() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // First set to ACTIVE_USE
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        
        // Then mark as waste using declareWaste
        uint256 newActivity = ACTIVITY_LEVEL / 2;
        vm.prank(facility1);
        tracker.declareWaste(tokenId, newActivity);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.WASTE));
        assertEq(asset.activityLevel, newActivity);
    }

    function test_UpdateStatus_ToWaste_Reverts() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        
        // Cannot use updateStatus for WASTE
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: use declareWaste instead");
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.WASTE);
    }

    function test_UpdateStatus_ToDisposed_Regulator() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // Set to WASTE first
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        vm.prank(facility1);
        tracker.declareWaste(tokenId, ACTIVITY_LEVEL);
        
        // Regulator can dispose
        vm.prank(regulator);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.DISPOSED);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.DISPOSED));
    }

    function test_UpdateStatus_ToDisposed_OwnerSuccess() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        vm.prank(facility1);
        tracker.declareWaste(tokenId, ACTIVITY_LEVEL);
        
        // Owner can now dispose
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.DISPOSED);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.DISPOSED));
    }

    function test_UpdateStatus_InvalidTransition() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // Cannot skip from REGISTERED to WASTE (via declareWaste)
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: can only mark active assets as waste");
        tracker.declareWaste(tokenId, ACTIVITY_LEVEL);
    }

    function test_UpdateStatus_RegulatorCanUpdateAny() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // Regulator can update status even if not owner
        vm.prank(regulator);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(uint256(asset.status), uint256(IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE));
    }

    // ============ Location Update Tests ============

    function test_UpdateLocation_Success() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        tracker.updateLocation(tokenId, JAKARTA_LAT, JAKARTA_LON);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(asset.lastLatitude, JAKARTA_LAT);
        assertEq(asset.lastLongitude, JAKARTA_LON);
    }

    function test_UpdateLocation_InvalidCoordinates() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: invalid latitude");
        tracker.updateLocation(tokenId, 100000000, JAKARTA_LON);
    }

    function test_UpdateLocation_RegulatorCanUpdate() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        vm.prank(regulator);
        tracker.updateLocation(tokenId, JAKARTA_LAT, JAKARTA_LON);
        
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        assertEq(asset.lastLatitude, JAKARTA_LAT);
        assertEq(asset.lastLongitude, JAKARTA_LON);
    }

    // ============ Edge Cases ============

    function test_TransferDisposedAsset_Fails() public {
        vm.prank(facility1);
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        // Dispose asset
        vm.prank(facility1);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.ACTIVE_USE);
        vm.prank(facility1);
        tracker.declareWaste(tokenId, ACTIVITY_LEVEL);
        vm.prank(regulator);
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.DISPOSED);
        
        // Cannot transfer disposed asset
        vm.prank(facility1);
        vm.expectRevert("RadioactiveAssetTracker: cannot transfer disposed asset");
        tracker.initiateTransfer(tokenId, facility2);
    }

    function test_GetAsset_NonExistent() public {
        vm.expectRevert("RadioactiveAssetTracker: asset does not exist");
        tracker.getAsset(999);
    }

    function test_AssetExists_ReturnsFalse() public {
        assertFalse(tracker.assetExists(999));
    }
}




