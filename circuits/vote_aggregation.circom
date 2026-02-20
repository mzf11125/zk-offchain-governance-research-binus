pragma circom 2.1.6;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

// Simplified aggregation for fixed batch size
// In production, use recursive SNARK verification
template VoteAggregation(batchSize) {
    // Private inputs - individual vote proofs data
    signal input nullifiers[batchSize];
    signal input voteChoices[batchSize];
    signal input votingWeights[batchSize];
    
    // Public inputs
    signal input proposalID;
    signal input merkleRoot;
    signal input quorumThreshold;    // Minimum participation (in weight units)
    signal input approvalThreshold;  // Minimum approval percentage (0-100)
    
    // Outputs
    signal output totalYesWeight;
    signal output totalNoWeight;
    signal output totalAbstainWeight;
    signal output totalWeight;
    signal output meetsQuorum;
    signal output meetsApproval;
    
    // 1. Verify all nullifiers are unique
    component nullifierChecks[batchSize * (batchSize - 1) / 2];
    var checkIdx = 0;
    for (var i = 0; i < batchSize; i++) {
        for (var j = i + 1; j < batchSize; j++) {
            nullifierChecks[checkIdx] = IsEqual();
            nullifierChecks[checkIdx].in[0] <== nullifiers[i];
            nullifierChecks[checkIdx].in[1] <== nullifiers[j];
            nullifierChecks[checkIdx].out === 0; // Must be different
            checkIdx++;
        }
    }
    
    // 2. Accumulate vote tallies
    signal yesWeights[batchSize + 1];
    signal noWeights[batchSize + 1];
    signal abstainWeights[batchSize + 1];
    
    yesWeights[0] <== 0;
    noWeights[0] <== 0;
    abstainWeights[0] <== 0;
    
    component isYes[batchSize];
    component isNo[batchSize];
    component isAbstain[batchSize];
    
    for (var i = 0; i < batchSize; i++) {
        // Check vote choice
        isYes[i] = IsEqual();
        isYes[i].in[0] <== voteChoices[i];
        isYes[i].in[1] <== 1;
        
        isNo[i] = IsEqual();
        isNo[i].in[0] <== voteChoices[i];
        isNo[i].in[1] <== 2;
        
        isAbstain[i] = IsEqual();
        isAbstain[i].in[0] <== voteChoices[i];
        isAbstain[i].in[1] <== 0;
        
        // Accumulate weights
        yesWeights[i + 1] <== yesWeights[i] + (isYes[i].out * votingWeights[i]);
        noWeights[i + 1] <== noWeights[i] + (isNo[i].out * votingWeights[i]);
        abstainWeights[i + 1] <== abstainWeights[i] + (isAbstain[i].out * votingWeights[i]);
    }
    
    totalYesWeight <== yesWeights[batchSize];
    totalNoWeight <== noWeights[batchSize];
    totalAbstainWeight <== abstainWeights[batchSize];
    totalWeight <== totalYesWeight + totalNoWeight + totalAbstainWeight;
    
    // 3. Check quorum threshold
    component quorumCheck = GreaterEqThan(64);
    quorumCheck.in[0] <== totalWeight;
    quorumCheck.in[1] <== quorumThreshold;
    meetsQuorum <== quorumCheck.out;
    
    // 4. Check approval threshold
    // approval = (yesWeight * 100) / (yesWeight + noWeight) >= approvalThreshold
    signal votedWeight;
    votedWeight <== totalYesWeight + totalNoWeight;
    
    signal yesPercentage;
    yesPercentage <== totalYesWeight * 100;
    
    signal approvalTarget;
    approvalTarget <== votedWeight * approvalThreshold;
    
    component approvalCheck = GreaterEqThan(64);
    approvalCheck.in[0] <== yesPercentage;
    approvalCheck.in[1] <== approvalTarget;
    meetsApproval <== approvalCheck.out;
}

component main {public [proposalID, merkleRoot, quorumThreshold, approvalThreshold]} = VoteAggregation(10);
