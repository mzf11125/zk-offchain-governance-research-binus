const snarkjs = require("snarkjs");
const { buildPoseidon } = require("circomlibjs");
const fs = require("fs");

async function testVoteAggregationProof() {
    console.log("\n=== Testing Vote Aggregation Proof Generation ===\n");
    
    // Sample input for 10 votes
    const input = {
        nullifiers: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
        voteChoices: [1, 1, 2, 1, 0, 1, 2, 1, 1, 0], // 6 yes, 2 no, 2 abstain
        votingWeights: [100, 100, 100, 100, 100, 100, 100, 100, 100, 100],
        proposalID: 1,
        merkleRoot: "12345",
        quorumThreshold: 500,
        approvalThreshold: 60
    };
    
    console.log("Input:");
    console.log("  Votes: 6 YES, 2 NO, 2 ABSTAIN");
    console.log("  Total weight: 1000");
    console.log("  Quorum threshold: 500");
    console.log("  Approval threshold: 60%");
    console.log("");
    
    console.log("Generating proof (this may take 10-30 seconds)...");
    const startTime = Date.now();
    
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
        input,
        "build/vote_aggregation_js/vote_aggregation.wasm",
        "build/vote_aggregation_final.zkey"
    );
    
    const endTime = Date.now();
    console.log(`✅ Proof generated in ${((endTime - startTime) / 1000).toFixed(2)} seconds`);
    console.log("");
    
    console.log("Public Signals:");
    console.log("  Total YES weight:", publicSignals[0]);
    console.log("  Total NO weight:", publicSignals[1]);
    console.log("  Total ABSTAIN weight:", publicSignals[2]);
    console.log("  Total weight:", publicSignals[3]);
    console.log("  Meets quorum:", publicSignals[4] === "1" ? "YES" : "NO");
    console.log("  Meets approval:", publicSignals[5] === "1" ? "YES" : "NO");
    console.log("");
    
    // Verify the proof
    console.log("Verifying proof...");
    const vKey = JSON.parse(fs.readFileSync("build/vote_aggregation_verification_key.json"));
    
    const res = await snarkjs.groth16.verify(vKey, publicSignals, proof);
    
    if (res === true) {
        console.log("✅ Proof verification PASSED!");
    } else {
        console.log("❌ Proof verification FAILED!");
    }
    
    console.log("");
    console.log("Proof size:", JSON.stringify(proof).length, "bytes");
    
    // Save proof for on-chain submission
    fs.writeFileSync("build/test_proof.json", JSON.stringify({ proof, publicSignals }, null, 2));
    console.log("Proof saved to build/test_proof.json");
}

async function testVoteGenerationProof() {
    console.log("\n=== Testing Vote Generation Proof ===\n");
    
    const poseidon = await buildPoseidon();
    
    // Build a proper 20-level Merkle tree with the leaf
    const leaf = poseidon.F.toString(poseidon([1000]));
    console.log("Leaf:", leaf);
    
    // Calculate root by hashing up the tree with zero siblings
    let currentHash = BigInt(leaf);
    const pathElements = [];
    const pathIndices = [];
    
    for (let i = 0; i < 20; i++) {
        const sibling = BigInt(0);
        pathElements.push(sibling.toString());
        pathIndices.push(0); // Current hash is on the left
        
        // Hash current with sibling
        currentHash = poseidon.F.toObject(poseidon([currentHash, sibling]));
    }
    
    const root = currentHash.toString();
    console.log("Calculated Merkle root:", root);
    
    const input = {
        voterPrivateKey: "123456789",
        voteChoice: 1, // YES
        votingWeight: 100,
        leaf: leaf,
        pathElements: pathElements,
        pathIndices: pathIndices,
        proposalID: 1,
        merkleRoot: root
    };
    
    console.log("Generating vote proof...");
    const startTime = Date.now();
    
    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
        input,
        "build/vote_generation_js/vote_generation.wasm",
        "build/vote_generation_final.zkey"
    );
    
    const endTime = Date.now();
    console.log(`✅ Proof generated in ${((endTime - startTime) / 1000).toFixed(2)} seconds`);
    console.log("");
    
    console.log("Public Signals:");
    console.log("  Nullifier:", publicSignals[0]);
    console.log("  Vote choice:", publicSignals[1], "(1=YES)");
    console.log("  Voting weight:", publicSignals[2]);
    console.log("");
    
    // Verify
    const vKey = JSON.parse(fs.readFileSync("build/vote_generation_verification_key.json"));
    const res = await snarkjs.groth16.verify(vKey, publicSignals, proof);
    
    console.log(res ? "✅ Proof verification PASSED!" : "❌ Proof verification FAILED!");
}

async function main() {
    try {
        await testVoteAggregationProof();
        await testVoteGenerationProof();
        
        console.log("\n=== All Proof Tests Completed Successfully! ===\n");
    } catch (error) {
        console.error("Error:", error.message);
        process.exit(1);
    }
}

main();
