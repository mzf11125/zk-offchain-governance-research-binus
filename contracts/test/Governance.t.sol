// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/VoterRegistry.sol";
import "../src/GovernanceCore.sol";
import "../src/Executors.sol";

contract GovernanceTest is Test {
    VoterRegistry public registry;
    GovernanceCore public governance;
    TreasuryExecutor public treasury;
    
    address public admin = address(1);
    address public voter1 = address(2);
    address public voter2 = address(3);
    
    function setUp() public {
        vm.startPrank(admin);
        
        registry = new VoterRegistry();
        governance = new GovernanceCore(address(registry));
        treasury = new TreasuryExecutor(address(governance));
        
        vm.stopPrank();
    }
    
    function testRegisterVoter() public {
        vm.prank(admin);
        
        bytes32 didCommitment = keccak256(abi.encodePacked(voter1, "publicKey"));
        registry.registerVoter(didCommitment, 100);
        
        assertTrue(registry.registeredVoters(didCommitment));
        assertEq(registry.voterWeights(didCommitment), 100);
    }
    
    function testBatchRegisterVoters() public {
        vm.prank(admin);
        
        bytes32[] memory commitments = new bytes32[](2);
        commitments[0] = keccak256(abi.encodePacked(voter1, "key1"));
        commitments[1] = keccak256(abi.encodePacked(voter2, "key2"));
        
        uint256[] memory weights = new uint256[](2);
        weights[0] = 100;
        weights[1] = 200;
        
        registry.registerVotersBatch(commitments, weights);
        
        assertTrue(registry.registeredVoters(commitments[0]));
        assertTrue(registry.registeredVoters(commitments[1]));
        assertEq(registry.voterWeights(commitments[1]), 200);
    }
    
    function testCreateSnapshot() public {
        vm.prank(admin);
        
        bytes32 merkleRoot = keccak256("merkleRoot");
        uint256 snapshotId = registry.createSnapshot(merkleRoot, 100);
        
        VoterRegistry.Snapshot memory snapshot = registry.getSnapshot(snapshotId);
        assertEq(snapshot.merkleRoot, merkleRoot);
        assertEq(snapshot.totalVoters, 100);
    }
    
    function testCreateProposal() public {
        vm.prank(admin);
        registry.createSnapshot(keccak256("root"), 100);
        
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
            1000,
            51
        );
        
        GovernanceCore.Proposal memory proposal = governance.getProposal(proposalId);
        assertEq(uint(proposal.state), uint(GovernanceCore.ProposalState.Active));
        assertEq(proposal.quorumThreshold, 1000);
        assertEq(proposal.approvalThreshold, 51);
    }
    
    function testUpdateThresholds() public {
        vm.prank(admin);
        governance.updateThresholds(2000, 60);
        
        assertEq(governance.defaultQuorumThreshold(), 2000);
        assertEq(governance.defaultApprovalThreshold(), 60);
    }
    
    function testTreasuryExecutor() public {
        vm.deal(address(treasury), 10 ether);
        
        vm.prank(address(governance));
        bytes memory data = abi.encode(voter1, 1 ether, address(0));
        treasury.execute(data);
        
        assertEq(voter1.balance, 1 ether);
    }
}
