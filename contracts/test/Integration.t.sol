// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/VoterRegistry.sol";
import "../src/GovernanceCore.sol";
import "../src/ProofVerifier.sol";
import "../src/Executors.sol";

contract IntegrationTest is Test {
    VoterRegistry public registry;
    GovernanceCore public governance;
    ProofVerifier public verifier;
    TreasuryExecutor public treasury;
    
    address public admin = address(1);
    address public voter1 = address(2);
    address public voter2 = address(3);
    address public voter3 = address(4);
    
    function setUp() public {
        vm.startPrank(admin);
        
        registry = new VoterRegistry();
        governance = new GovernanceCore(address(registry));
        verifier = new ProofVerifier(address(governance), address(0)); // Mock verifier
        treasury = new TreasuryExecutor(address(governance));
        
        // Fund treasury
        vm.deal(address(treasury), 10 ether);
        
        vm.stopPrank();
    }
    
    function testFullGovernanceWorkflow() public {
        console.log("\n=== Full Governance Workflow Test ===\n");
        
        // Step 1: Register voters
        console.log("Step 1: Registering voters...");
        vm.startPrank(admin);
        
        bytes32[] memory commitments = new bytes32[](3);
        commitments[0] = keccak256(abi.encodePacked(voter1, "key1"));
        commitments[1] = keccak256(abi.encodePacked(voter2, "key2"));
        commitments[2] = keccak256(abi.encodePacked(voter3, "key3"));
        
        uint256[] memory weights = new uint256[](3);
        weights[0] = 100;
        weights[1] = 200;
        weights[2] = 300;
        
        registry.registerVotersBatch(commitments, weights);
        console.log("  Registered 3 voters with total weight:", weights[0] + weights[1] + weights[2]);
        
        // Step 2: Create snapshot
        console.log("\nStep 2: Creating snapshot...");
        bytes32 merkleRoot = keccak256("merkleRoot");
        uint256 snapshotId = registry.createSnapshot(merkleRoot, 3);
        console.log("  Snapshot ID:", snapshotId);
        console.log("  Merkle Root:", vm.toString(merkleRoot));
        
        // Step 3: Create proposal
        console.log("\nStep 3: Creating proposal...");
        address[] memory targets = new address[](1);
        targets[0] = address(treasury);
        
        uint256[] memory values = new uint256[](1);
        values[0] = 0;
        
        bytes[] memory actions = new bytes[](1);
        actions[0] = abi.encode(voter1, 1 ether, address(0));
        
        uint256 proposalId = governance.createProposal(
            "Transfer 1 ETH to voter1",
            targets,
            values,
            actions,
            400,  // 400 weight quorum (66% of 600 total)
            60    // 60% approval
        );
        
        console.log("  Proposal ID:", proposalId);
        console.log("  Quorum threshold: 400 weight");
        console.log("  Approval threshold: 60%");
        
        vm.stopPrank();
        
        // Step 4: Simulate vote aggregation (off-chain)
        console.log("\nStep 4: Simulating off-chain voting...");
        console.log("  Voter 1 (weight 100): YES");
        console.log("  Voter 2 (weight 200): YES");
        console.log("  Voter 3 (weight 300): NO");
        console.log("  Total votes: 600 weight");
        console.log("  Yes votes: 300 weight (50%)");
        console.log("  No votes: 300 weight (50%)");
        
        // Step 5: Submit proof (simulated)
        console.log("\nStep 5: Submitting aggregated proof...");
        
        bytes32[] memory nullifiers = new bytes32[](3);
        nullifiers[0] = keccak256(abi.encodePacked(proposalId, uint256(1)));
        nullifiers[1] = keccak256(abi.encodePacked(proposalId, uint256(2)));
        nullifiers[2] = keccak256(abi.encodePacked(proposalId, uint256(3)));
        
        bool meetsQuorum = true;  // 600 >= 400
        bool meetsApproval = false; // 50% < 60%
        
        vm.prank(address(verifier));
        governance.submitProof(proposalId, nullifiers, meetsQuorum, meetsApproval);
        
        console.log("  Proof verified!");
        console.log("  Meets quorum:", meetsQuorum);
        console.log("  Meets approval:", meetsApproval);
        
        // Step 6: Check proposal state
        console.log("\nStep 6: Checking proposal state...");
        GovernanceCore.Proposal memory proposal = governance.getProposal(proposalId);
        
        if (proposal.state == GovernanceCore.ProposalState.Defeated) {
            console.log("  Proposal DEFEATED (did not meet approval threshold)");
        } else if (proposal.state == GovernanceCore.ProposalState.Succeeded) {
            console.log("  Proposal SUCCEEDED");
        }
        
        assertEq(uint(proposal.state), uint(GovernanceCore.ProposalState.Defeated));
        
        console.log("\n=== Test Passed! ===\n");
    }
    
    function testSuccessfulProposal() public {
        console.log("\n=== Successful Proposal Test ===\n");
        
        // Setup
        vm.startPrank(admin);
        
        bytes32[] memory commitments = new bytes32[](3);
        commitments[0] = keccak256(abi.encodePacked(voter1, "key1"));
        commitments[1] = keccak256(abi.encodePacked(voter2, "key2"));
        commitments[2] = keccak256(abi.encodePacked(voter3, "key3"));
        
        uint256[] memory weights = new uint256[](3);
        weights[0] = 100;
        weights[1] = 200;
        weights[2] = 300;
        
        registry.registerVotersBatch(commitments, weights);
        registry.createSnapshot(keccak256("root"), 3);
        
        address[] memory targets = new address[](1);
        targets[0] = address(treasury);
        
        uint256[] memory values = new uint256[](1);
        values[0] = 0;
        
        bytes[] memory actions = new bytes[](1);
        actions[0] = abi.encodeWithSignature(
            "execute(bytes)",
            abi.encode(voter1, 1 ether, address(0))
        );
        
        uint256 proposalId = governance.createProposal(
            "Transfer 1 ETH",
            targets,
            values,
            actions,
            400,
            51  // Lower threshold
        );
        
        vm.stopPrank();
        
        console.log("Voting: 500 YES, 100 NO (83% approval)");
        
        // Submit proof with passing votes
        bytes32[] memory nullifiers = new bytes32[](3);
        nullifiers[0] = keccak256(abi.encodePacked(proposalId, uint256(1)));
        nullifiers[1] = keccak256(abi.encodePacked(proposalId, uint256(2)));
        nullifiers[2] = keccak256(abi.encodePacked(proposalId, uint256(3)));
        
        vm.prank(address(verifier));
        governance.submitProof(proposalId, nullifiers, true, true);
        
        GovernanceCore.Proposal memory proposal = governance.getProposal(proposalId);
        assertEq(uint(proposal.state), uint(GovernanceCore.ProposalState.Succeeded));
        
        console.log("Proposal SUCCEEDED!");
        
        // Fast forward past time-lock
        vm.warp(block.timestamp + 3 days + 2 days + 1);
        
        // Execute proposal
        uint256 balanceBefore = voter1.balance;
        governance.executeProposal(proposalId);
        uint256 balanceAfter = voter1.balance;
        
        assertEq(balanceAfter - balanceBefore, 1 ether);
        console.log("Proposal EXECUTED! Transferred 1 ETH to voter1");
        
        console.log("\n=== Test Passed! ===\n");
    }
    
    function testDoubleVotePrevention() public {
        console.log("\n=== Double Vote Prevention Test ===\n");
        
        vm.startPrank(admin);
        
        bytes32 commitment = keccak256(abi.encodePacked(voter1, "key1"));
        registry.registerVoter(commitment, 100);
        registry.createSnapshot(keccak256("root"), 1);
        
        address[] memory targets = new address[](1);
        targets[0] = address(treasury);
        
        uint256[] memory values = new uint256[](1);
        values[0] = 0;
        
        bytes[] memory actions = new bytes[](1);
        actions[0] = abi.encode(voter1, 1 ether, address(0));
        
        uint256 proposalId = governance.createProposal(
            "Test",
            targets,
            values,
            actions,
            50,
            51
        );
        
        vm.stopPrank();
        
        // First batch with nullifier1
        bytes32[] memory nullifiers1 = new bytes32[](1);
        nullifiers1[0] = keccak256(abi.encodePacked(proposalId, voter1));
        
        vm.prank(address(verifier));
        governance.submitProof(proposalId, nullifiers1, false, false); // Not enough votes yet
        
        console.log("First batch submitted successfully");
        
        // Try to submit second batch with same nullifier - should revert
        bytes32[] memory nullifiers2 = new bytes32[](1);
        nullifiers2[0] = keccak256(abi.encodePacked(proposalId, voter1)); // Same nullifier!
        
        vm.prank(address(verifier));
        vm.expectRevert("Nullifier already used");
        governance.submitProof(proposalId, nullifiers2, true, true);
        
        console.log("Second batch with duplicate nullifier REJECTED!");
        console.log("\n=== Test Passed! ===\n");
    }
}
