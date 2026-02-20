pragma circom 2.1.6;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/mux1.circom";

// Simplified Vote Generation Circuit
template VoteGeneration(levels) {
    // Private inputs
    signal input voterPrivateKey;
    signal input voteChoice;         // 0=abstain, 1=yes, 2=no
    signal input votingWeight;
    
    // Merkle proof inputs
    signal input leaf;
    signal input pathElements[levels];
    signal input pathIndices[levels];
    
    // Public inputs
    signal input proposalID;
    signal input merkleRoot;
    
    // Outputs
    signal output nullifier;
    signal output voteChoiceOut;
    signal output votingWeightOut;
    
    // 1. Generate nullifier
    component nullifierHash = Poseidon(2);
    nullifierHash.inputs[0] <== voterPrivateKey;
    nullifierHash.inputs[1] <== proposalID;
    nullifier <== nullifierHash.out;
    
    // 2. Verify Merkle proof using Mux
    component hashers[levels];
    component mux[levels];
    signal hashes[levels + 1];
    
    hashes[0] <== leaf;
    
    for (var i = 0; i < levels; i++) {
        // Use Mux to select left/right based on pathIndices
        mux[i] = MultiMux1(2);
        mux[i].c[0][0] <== hashes[i];
        mux[i].c[0][1] <== pathElements[i];
        mux[i].c[1][0] <== pathElements[i];
        mux[i].c[1][1] <== hashes[i];
        mux[i].s <== pathIndices[i];
        
        hashers[i] = Poseidon(2);
        hashers[i].inputs[0] <== mux[i].out[0];
        hashers[i].inputs[1] <== mux[i].out[1];
        hashes[i + 1] <== hashers[i].out;
    }
    
    // Verify root matches
    merkleRoot === hashes[levels];
    
    // 3. Constrain vote choice (0, 1, or 2)
    component choice0 = IsEqual();
    choice0.in[0] <== voteChoice;
    choice0.in[1] <== 0;
    
    component choice1 = IsEqual();
    choice1.in[0] <== voteChoice;
    choice1.in[1] <== 1;
    
    component choice2 = IsEqual();
    choice2.in[0] <== voteChoice;
    choice2.in[1] <== 2;
    
    signal validChoice;
    validChoice <== choice0.out + choice1.out + choice2.out;
    validChoice === 1;
    
    // 4. Output vote data
    voteChoiceOut <== voteChoice;
    votingWeightOut <== votingWeight;
}

component main {public [proposalID, merkleRoot]} = VoteGeneration(20);
