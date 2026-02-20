// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/VoterRegistry.sol";
import "../src/GovernanceCore.sol";
import "../src/ProofVerifier.sol";
import "../src/Executors.sol";

contract DeployScript is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 1. Deploy VoterRegistry
        VoterRegistry voterRegistry = new VoterRegistry();
        console.log("VoterRegistry deployed at:", address(voterRegistry));
        
        // 2. Deploy GovernanceCore
        GovernanceCore governanceCore = new GovernanceCore(address(voterRegistry));
        console.log("GovernanceCore deployed at:", address(governanceCore));
        
        // 3. Deploy Executors
        TreasuryExecutor treasuryExecutor = new TreasuryExecutor(address(governanceCore));
        console.log("TreasuryExecutor deployed at:", address(treasuryExecutor));
        
        ParameterExecutor parameterExecutor = new ParameterExecutor(address(governanceCore));
        console.log("ParameterExecutor deployed at:", address(parameterExecutor));
        
        UpgradeExecutor upgradeExecutor = new UpgradeExecutor(address(governanceCore), address(0));
        console.log("UpgradeExecutor deployed at:", address(upgradeExecutor));
        
        // 4. Deploy ProofVerifier (placeholder - actual verifier generated from circuits)
        address aggregationVerifier = address(0); // Replace with actual verifier address
        ProofVerifier proofVerifier = new ProofVerifier(address(governanceCore), aggregationVerifier);
        console.log("ProofVerifier deployed at:", address(proofVerifier));
        
        vm.stopBroadcast();
        
        // Save deployment addresses
        string memory deploymentInfo = string(abi.encodePacked(
            "{\n",
            '  "voterRegistry": "', vm.toString(address(voterRegistry)), '",\n',
            '  "governanceCore": "', vm.toString(address(governanceCore)), '",\n',
            '  "treasuryExecutor": "', vm.toString(address(treasuryExecutor)), '",\n',
            '  "parameterExecutor": "', vm.toString(address(parameterExecutor)), '",\n',
            '  "upgradeExecutor": "', vm.toString(address(upgradeExecutor)), '",\n',
            '  "proofVerifier": "', vm.toString(address(proofVerifier)), '"\n',
            "}"
        ));
        
        vm.writeFile("deployments.json", deploymentInfo);
        console.log("\nDeployment addresses saved to deployments.json");
    }
}
