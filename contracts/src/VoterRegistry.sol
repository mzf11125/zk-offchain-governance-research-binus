// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title VoterRegistry
/// @notice Chain-agnostic voter registry with DID-based eligibility and Merkle snapshots
contract VoterRegistry {
    struct Snapshot {
        bytes32 merkleRoot;
        uint256 blockNumber;
        uint256 timestamp;
        uint256 totalVoters;
    }
    
    mapping(bytes32 => bool) public registeredVoters; // DID commitment => registered
    mapping(bytes32 => uint256) public voterWeights;  // DID commitment => voting weight
    mapping(uint256 => Snapshot) public snapshots;    // Snapshot ID => Snapshot
    
    uint256 public snapshotCount;
    address public admin;
    
    event VoterRegistered(bytes32 indexed didCommitment, uint256 weight);
    event VoterRemoved(bytes32 indexed didCommitment);
    event VoterWeightUpdated(bytes32 indexed didCommitment, uint256 newWeight);
    event SnapshotCreated(uint256 indexed snapshotId, bytes32 merkleRoot, uint256 totalVoters);
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Only admin");
        _;
    }
    
    constructor() {
        admin = msg.sender;
    }
    
    /// @notice Register a voter with DID commitment
    /// @param didCommitment Hash(DID + publicKey)
    /// @param weight Voting weight
    function registerVoter(bytes32 didCommitment, uint256 weight) external onlyAdmin {
        require(!registeredVoters[didCommitment], "Already registered");
        require(weight > 0, "Weight must be > 0");
        
        registeredVoters[didCommitment] = true;
        voterWeights[didCommitment] = weight;
        
        emit VoterRegistered(didCommitment, weight);
    }
    
    /// @notice Batch register voters
    function registerVotersBatch(bytes32[] calldata didCommitments, uint256[] calldata weights) external onlyAdmin {
        require(didCommitments.length == weights.length, "Length mismatch");
        
        for (uint256 i = 0; i < didCommitments.length; i++) {
            if (!registeredVoters[didCommitments[i]] && weights[i] > 0) {
                registeredVoters[didCommitments[i]] = true;
                voterWeights[didCommitments[i]] = weights[i];
                emit VoterRegistered(didCommitments[i], weights[i]);
            }
        }
    }
    
    /// @notice Remove a voter
    function removeVoter(bytes32 didCommitment) external onlyAdmin {
        require(registeredVoters[didCommitment], "Not registered");
        
        registeredVoters[didCommitment] = false;
        voterWeights[didCommitment] = 0;
        
        emit VoterRemoved(didCommitment);
    }
    
    /// @notice Update voter weight
    function updateVoterWeight(bytes32 didCommitment, uint256 newWeight) external onlyAdmin {
        require(registeredVoters[didCommitment], "Not registered");
        require(newWeight > 0, "Weight must be > 0");
        
        voterWeights[didCommitment] = newWeight;
        
        emit VoterWeightUpdated(didCommitment, newWeight);
    }
    
    /// @notice Create snapshot with Merkle root
    /// @param merkleRoot Root of Merkle tree containing all registered voters
    /// @param totalVoters Total number of voters in snapshot
    function createSnapshot(bytes32 merkleRoot, uint256 totalVoters) external onlyAdmin returns (uint256) {
        require(merkleRoot != bytes32(0), "Invalid root");
        
        uint256 snapshotId = snapshotCount++;
        
        snapshots[snapshotId] = Snapshot({
            merkleRoot: merkleRoot,
            blockNumber: block.number,
            timestamp: block.timestamp,
            totalVoters: totalVoters
        });
        
        emit SnapshotCreated(snapshotId, merkleRoot, totalVoters);
        
        return snapshotId;
    }
    
    /// @notice Get snapshot details
    function getSnapshot(uint256 snapshotId) external view returns (Snapshot memory) {
        require(snapshotId < snapshotCount, "Invalid snapshot");
        return snapshots[snapshotId];
    }
    
    /// @notice Transfer admin role
    function transferAdmin(address newAdmin) external onlyAdmin {
        require(newAdmin != address(0), "Invalid address");
        admin = newAdmin;
    }
}
