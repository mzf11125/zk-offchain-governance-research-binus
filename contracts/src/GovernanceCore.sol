// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./VoterRegistry.sol";

/// @title GovernanceCore
/// @notice Proposal lifecycle management with configurable thresholds
contract GovernanceCore {
    enum ProposalState { Pending, Active, Succeeded, Defeated, Executed, Cancelled }
    
    struct Proposal {
        uint256 id;
        address proposer;
        string description;
        bytes[] actions;          // Encoded function calls
        address[] targets;        // Target contracts
        uint256[] values;         // ETH values
        uint256 snapshotId;       // Voter registry snapshot
        uint256 quorumThreshold;  // Minimum participation weight
        uint256 approvalThreshold; // Minimum approval % (0-100)
        uint256 startTime;
        uint256 endTime;
        uint256 executionDelay;   // Time-lock delay
        ProposalState state;
        bool proofSubmitted;
    }
    
    VoterRegistry public voterRegistry;
    
    mapping(uint256 => Proposal) public proposals;
    mapping(bytes32 => bool) public usedNullifiers;
    
    uint256 public proposalCount;
    uint256 public defaultQuorumThreshold;
    uint256 public defaultApprovalThreshold;
    uint256 public defaultVotingPeriod;
    uint256 public defaultExecutionDelay;
    
    address public governance; // Can update thresholds
    
    event ProposalCreated(
        uint256 indexed proposalId,
        address indexed proposer,
        uint256 snapshotId,
        uint256 startTime,
        uint256 endTime
    );
    event ProposalStateChanged(uint256 indexed proposalId, ProposalState newState);
    event ProofSubmitted(uint256 indexed proposalId, bool meetsQuorum, bool meetsApproval);
    event ProposalExecuted(uint256 indexed proposalId);
    event ThresholdsUpdated(uint256 quorum, uint256 approval);
    
    modifier onlyGovernance() {
        require(msg.sender == governance, "Only governance");
        _;
    }
    
    constructor(address _voterRegistry) {
        voterRegistry = VoterRegistry(_voterRegistry);
        governance = msg.sender;
        
        // Default thresholds
        defaultQuorumThreshold = 1000;  // 1000 weight units
        defaultApprovalThreshold = 51;   // 51%
        defaultVotingPeriod = 3 days;
        defaultExecutionDelay = 2 days;
    }
    
    /// @notice Create a new proposal
    function createProposal(
        string calldata description,
        address[] calldata targets,
        uint256[] calldata values,
        bytes[] calldata actions,
        uint256 customQuorum,
        uint256 customApproval
    ) external returns (uint256) {
        require(targets.length == values.length && values.length == actions.length, "Length mismatch");
        
        uint256 proposalId = proposalCount++;
        Proposal storage proposal = proposals[proposalId];
        
        proposal.id = proposalId;
        proposal.proposer = msg.sender;
        proposal.description = description;
        proposal.snapshotId = voterRegistry.snapshotCount();
        proposal.quorumThreshold = customQuorum > 0 ? customQuorum : defaultQuorumThreshold;
        proposal.approvalThreshold = customApproval > 0 ? customApproval : defaultApprovalThreshold;
        proposal.startTime = block.timestamp;
        proposal.endTime = block.timestamp + defaultVotingPeriod;
        proposal.executionDelay = defaultExecutionDelay;
        proposal.state = ProposalState.Active;
        proposal.proofSubmitted = false;
        
        // Store arrays
        for (uint256 i = 0; i < targets.length; i++) {
            proposal.targets.push(targets[i]);
            proposal.values.push(values[i]);
            proposal.actions.push(actions[i]);
        }
        
        emit ProposalCreated(proposalId, msg.sender, proposal.snapshotId, proposal.startTime, proposal.endTime);
        
        return proposalId;
    }
    
    /// @notice Submit aggregated proof (called by verifier contract)
    function submitProof(
        uint256 proposalId,
        bytes32[] calldata nullifiers,
        bool meetsQuorum,
        bool meetsApproval
    ) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.state == ProposalState.Active, "Not active");
        require(block.timestamp <= proposal.endTime, "Voting ended");
        
        // Mark nullifiers as used
        for (uint256 i = 0; i < nullifiers.length; i++) {
            require(!usedNullifiers[nullifiers[i]], "Nullifier already used");
            usedNullifiers[nullifiers[i]] = true;
        }
        
        proposal.proofSubmitted = true;
        
        // Update state based on results (only if this is final submission)
        if (meetsQuorum && meetsApproval) {
            proposal.state = ProposalState.Succeeded;
            emit ProposalStateChanged(proposalId, ProposalState.Succeeded);
        } else if (meetsQuorum && !meetsApproval) {
            proposal.state = ProposalState.Defeated;
            emit ProposalStateChanged(proposalId, ProposalState.Defeated);
        }
        // If quorum not met yet, keep Active for more batches
        
        emit ProofSubmitted(proposalId, meetsQuorum, meetsApproval);
    }
    
    /// @notice Execute a succeeded proposal after time-lock
    function executeProposal(uint256 proposalId) external {
        Proposal storage proposal = proposals[proposalId];
        require(proposal.state == ProposalState.Succeeded, "Not succeeded");
        require(block.timestamp >= proposal.endTime + proposal.executionDelay, "Time-lock active");
        
        proposal.state = ProposalState.Executed;
        
        // Execute actions
        for (uint256 i = 0; i < proposal.targets.length; i++) {
            (bool success, ) = proposal.targets[i].call{value: proposal.values[i]}(proposal.actions[i]);
            require(success, "Execution failed");
        }
        
        emit ProposalExecuted(proposalId);
        emit ProposalStateChanged(proposalId, ProposalState.Executed);
    }
    
    /// @notice Update default thresholds (governance only)
    function updateThresholds(uint256 newQuorum, uint256 newApproval) external onlyGovernance {
        require(newApproval <= 100, "Invalid approval %");
        
        defaultQuorumThreshold = newQuorum;
        defaultApprovalThreshold = newApproval;
        
        emit ThresholdsUpdated(newQuorum, newApproval);
    }
    
    /// @notice Get proposal details
    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        return proposals[proposalId];
    }
}
