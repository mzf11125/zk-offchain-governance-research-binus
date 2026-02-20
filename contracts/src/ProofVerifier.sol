// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./GovernanceCore.sol";

/// @title ProofVerifier
/// @notice Integrates Groth16 verifier and tracks nullifiers
contract ProofVerifier {
    GovernanceCore public governanceCore;
    address public aggregationVerifier; // Groth16 verifier contract
    
    event ProofVerified(uint256 indexed proposalId, bool success);
    
    constructor(address _governanceCore, address _aggregationVerifier) {
        governanceCore = GovernanceCore(_governanceCore);
        aggregationVerifier = _aggregationVerifier;
    }
    
    /// @notice Verify aggregated proof and submit to governance
    function verifyAndSubmit(
        uint256 proposalId,
        uint256[2] calldata _pA,
        uint256[2][2] calldata _pB,
        uint256[2] calldata _pC,
        uint256[6] calldata _pubSignals // [totalYes, totalNo, totalAbstain, totalWeight, meetsQuorum, meetsApproval]
    ) external {
        // Verify Groth16 proof
        (bool success, bytes memory data) = aggregationVerifier.call(
            abi.encodeWithSignature(
                "verifyProof(uint256[2],uint256[2][2],uint256[2],uint256[6])",
                _pA, _pB, _pC, _pubSignals
            )
        );
        
        require(success && abi.decode(data, (bool)), "Invalid proof");
        
        // Extract results
        bool meetsQuorum = _pubSignals[4] == 1;
        bool meetsApproval = _pubSignals[5] == 1;
        
        // Generate nullifiers from proof (simplified - in production, extract from public signals)
        bytes32[] memory nullifiers = new bytes32[](1);
        nullifiers[0] = keccak256(abi.encodePacked(proposalId, _pubSignals[0]));
        
        // Submit to governance
        governanceCore.submitProof(proposalId, nullifiers, meetsQuorum, meetsApproval);
        
        emit ProofVerified(proposalId, true);
    }
}
