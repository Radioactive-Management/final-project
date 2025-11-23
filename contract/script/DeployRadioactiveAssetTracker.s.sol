// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {RadioactiveAssetTracker} from "../src/RadioactiveAssetTracker.sol";

/**
 * @title DeployRadioactiveAssetTracker
 * @notice Deployment script for Radioactive Asset Tracker contract
 * @dev This script deploys the contract and sets up initial roles
 * 
 * Usage:
 *   forge script script/DeployRadioactiveAssetTracker.s.sol:DeployRadioactiveAssetTracker --rpc-url <RPC_URL> --broadcast --verify
 */
contract DeployRadioactiveAssetTracker is Script {
    RadioactiveAssetTracker public tracker;
    
    // Deployment parameters - can be set via environment variables or modified here
    string public constant TOKEN_NAME = "Radioactive Asset Tracker";
    string public constant TOKEN_SYMBOL = "RAT";
    
    function run() public returns (RadioactiveAssetTracker) {
        // Get deployer address from private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying from address:", deployer);
        console.log("Balance:", deployer.balance);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy contract
        tracker = new RadioactiveAssetTracker(
            TOKEN_NAME,
            TOKEN_SYMBOL,
            deployer
        );
        
        console.log("RadioactiveAssetTracker deployed at:", address(tracker));
        console.log("Admin (deployer):", deployer);
        
        // Optional: Setup initial roles if needed
        // Uncomment and modify as needed:
        // address regulator = vm.envAddress("REGULATOR_ADDRESS");
        // address facility1 = vm.envAddress("FACILITY1_ADDRESS");
        // address facility2 = vm.envAddress("FACILITY2_ADDRESS");
        // 
        // tracker.grantRole(tracker.REGULATOR_ROLE(), regulator);
        // tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility1);
        // tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facility2);
        
        vm.stopBroadcast();
        
        return tracker;
    }
    
    /**
     * @notice Helper function to grant roles after deployment
     * @dev Can be called separately if needed
     */
    function grantRoles(
        address regulator,
        address[] memory facilities
    ) public {
        require(address(tracker) != address(0), "Contract not deployed");
        
        vm.startBroadcast();
        
        if (regulator != address(0)) {
            tracker.grantRole(tracker.REGULATOR_ROLE(), regulator);
            console.log("Granted REGULATOR_ROLE to:", regulator);
        }
        
        for (uint256 i = 0; i < facilities.length; i++) {
            if (facilities[i] != address(0)) {
                tracker.grantRole(tracker.REGISTERED_FACILITY_ROLE(), facilities[i]);
                console.log("Granted REGISTERED_FACILITY_ROLE to:", facilities[i]);
            }
        }
        
        vm.stopBroadcast();
    }
}

