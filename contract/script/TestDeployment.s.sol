// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {RadioactiveAssetTracker} from "../src/RadioactiveAssetTracker.sol";
import {IRadioactiveAssetTracker} from "../src/interfaces/IRadioactiveAssetTracker.sol";

/**
 * @title TestDeployment
 * @notice Script untuk uji coba interaksi dengan contract yang sudah di-deploy
 * @dev Menguji semua fitur utama: register, transfer, update status, dll
 * 
 * Usage:
 *   forge script script/TestDeployment.s.sol:TestDeployment --rpc-url <RPC_URL> --broadcast
 * 
 * Set environment variable:
 *   export CONTRACT_ADDRESS=<deployed_contract_address>
 *   export PRIVATE_KEY=<your_private_key>
 */
contract TestDeployment is Script {
    RadioactiveAssetTracker public tracker;
    
    // Test data
    bytes32 public constant SERIAL_HASH = keccak256("TEST-SERIAL-001");
    string public constant ISOTOPE_TYPE = "Co-60";
    uint256 public constant ACTIVITY_LEVEL = 1000000; // 1 MBq
    string public constant METADATA_URI = "ipfs://QmTestDeployment123";
    
    // GPS coordinates for Jakarta, Indonesia (scaled by 1e6)
    int256 public constant JAKARTA_LAT = -6208800;  // -6.2088 degrees
    int256 public constant JAKARTA_LON = 106845600; // 106.8456 degrees
    
    function run() public {
        // Get contract address from environment
        address contractAddress = vm.envAddress("CONTRACT_ADDRESS");
        tracker = RadioactiveAssetTracker(contractAddress);
        
        console.log("=== Testing Radioactive Asset Tracker ===");
        console.log("Contract Address:", contractAddress);
        
        // Get deployer
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        // Create test addresses (using deterministic addresses)
        address facility1 = vm.addr(deployerPrivateKey + 1);
        address facility2 = vm.addr(deployerPrivateKey + 2);
        address regulator = vm.addr(deployerPrivateKey + 3);
        
        console.log("\n=== Setup Roles ===");
        vm.startBroadcast(deployerPrivateKey);
        
        // Grant roles
        tracker.grantRole(tracker.REGULATOR_ROLE(), regulator);
        tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility1);
        tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility2);
        
        console.log("Granted REGULATOR_ROLE to:", regulator);
        console.log("Granted REGISTERED_FACILITY_ROLE to:", facility1);
        console.log("Granted REGISTERED_FACILITY_ROLE to:", facility2);
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 1: Register Asset ===");
        vm.startBroadcast(deployerPrivateKey + 1); // facility1
        
        uint256 tokenId = tracker.registerAsset(
            facility1,
            SERIAL_HASH,
            ISOTOPE_TYPE,
            ACTIVITY_LEVEL,
            METADATA_URI
        );
        
        console.log("Asset registered with Token ID:", tokenId);
        console.log("Owner:", tracker.ownerOf(tokenId));
        
        // Get asset info
        IRadioactiveAssetTracker.RadioactiveAsset memory asset = tracker.getAsset(tokenId);
        console.log("Isotope Type:", asset.isotopeType);
        console.log("Activity Level:", asset.activityLevel);
        console.log("Status:", uint256(asset.status)); // 0 = REGISTERED
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 2: Initiate Transfer ===");
        vm.startBroadcast(deployerPrivateKey + 1); // facility1
        
        tracker.initiateTransfer(tokenId, facility2);
        console.log("Transfer initiated from", facility1, "to", facility2);
        
        // Check pending transfer
        IRadioactiveAssetTracker.PendingTransfer memory pending = tracker.getPendingTransfer(tokenId);
        console.log("Pending transfer exists:", pending.exists);
        console.log("From:", pending.from);
        console.log("To:", pending.to);
        
        // Check status
        asset = tracker.getAsset(tokenId);
        console.log("Status after initiate:", uint256(asset.status)); // 1 = IN_TRANSIT
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 3: Confirm Transfer ===");
        vm.startBroadcast(deployerPrivateKey + 2); // facility2
        
        tracker.confirmTransfer(tokenId, JAKARTA_LAT, JAKARTA_LON);
        console.log("Transfer confirmed by", facility2);
        console.log("Location updated - Lat:", uint256(int256(JAKARTA_LAT)));
        console.log("Location updated - Lon:", uint256(int256(JAKARTA_LON)));
        
        // Check ownership
        console.log("New owner:", tracker.ownerOf(tokenId));
        
        // Check asset info
        asset = tracker.getAsset(tokenId);
        console.log("Status after confirm:", uint256(asset.status)); // 2 = ACTIVE_USE
        console.log("Current custodian:", asset.currentCustodian);
        console.log("Last latitude:", asset.lastLatitude);
        console.log("Last longitude:", asset.lastLongitude);
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 4: Update Status to WASTE ===");
        vm.startBroadcast(deployerPrivateKey + 2); // facility2
        
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.WASTE);
        console.log("Status updated to WASTE");
        
        asset = tracker.getAsset(tokenId);
        console.log("Current status:", uint256(asset.status)); // 3 = WASTE
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 5: Update Location ===");
        vm.startBroadcast(deployerPrivateKey + 2); // facility2
        
        // Update to different location (Bandung)
        int256 bandungLat = -6820000;  // -6.82 degrees
        int256 bandungLon = 107620000; // 107.62 degrees
        
        tracker.updateLocation(tokenId, bandungLat, bandungLon);
        console.log("Location updated to Bandung - Lat:", uint256(int256(bandungLat)));
        console.log("Location updated to Bandung - Lon:", uint256(int256(bandungLon)));
        
        asset = tracker.getAsset(tokenId);
        console.log("Last latitude:", asset.lastLatitude);
        console.log("Last longitude:", asset.lastLongitude);
        
        vm.stopBroadcast();
        
        console.log("\n=== Test 6: Regulator Disposes Asset ===");
        vm.startBroadcast(deployerPrivateKey + 3); // regulator
        
        tracker.updateStatus(tokenId, IRadioactiveAssetTracker.AssetStatus.DISPOSED);
        console.log("Regulator disposed the asset");
        
        asset = tracker.getAsset(tokenId);
        console.log("Final status:", uint256(asset.status)); // 4 = DISPOSED
        
        vm.stopBroadcast();
        
        console.log("\n=== All Tests Completed Successfully! ===");
    }
}

