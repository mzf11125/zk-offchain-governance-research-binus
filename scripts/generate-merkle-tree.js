const { buildPoseidon } = require("circomlibjs");
const fs = require("fs");

/**
 * Generate Merkle tree from registered voters
 * Usage: node generate-merkle-tree.js <voters.json>
 */

class MerkleTree {
  constructor(leaves) {
    this.leaves = leaves;
    this.layers = [leaves];
    this.buildTree();
  }

  async buildTree() {
    const poseidon = await buildPoseidon();
    let currentLayer = this.leaves;

    while (currentLayer.length > 1) {
      const nextLayer = [];
      for (let i = 0; i < currentLayer.length; i += 2) {
        const left = currentLayer[i];
        const right = i + 1 < currentLayer.length ? currentLayer[i + 1] : left;
        const hash = poseidon([BigInt(left), BigInt(right)]);
        nextLayer.push(poseidon.F.toString(hash));
      }
      this.layers.push(nextLayer);
      currentLayer = nextLayer;
    }
  }

  getRoot() {
    return this.layers[this.layers.length - 1][0];
  }

  getProof(index) {
    const proof = {
      pathElements: [],
      pathIndices: [],
    };

    let currentIndex = index;
    for (let i = 0; i < this.layers.length - 1; i++) {
      const layer = this.layers[i];
      const isLeft = currentIndex % 2 === 0;
      const siblingIndex = isLeft ? currentIndex + 1 : currentIndex - 1;

      if (siblingIndex < layer.length) {
        proof.pathElements.push(layer[siblingIndex]);
        proof.pathIndices.push(isLeft ? 0 : 1);
      }

      currentIndex = Math.floor(currentIndex / 2);
    }

    return proof;
  }
}

async function main() {
  const votersFile = process.argv[2] || "voters.json";

  if (!fs.existsSync(votersFile)) {
    console.error(`File not found: ${votersFile}`);
    console.log("\nExpected format:");
    console.log(JSON.stringify([
      { didCommitment: "0x1234...", weight: 100 },
      { didCommitment: "0x5678...", weight: 200 },
    ], null, 2));
    process.exit(1);
  }

  const voters = JSON.parse(fs.readFileSync(votersFile, "utf8"));
  console.log(`Loaded ${voters.length} voters`);

  // Create leaves (didCommitment as leaf value)
  const leaves = voters.map(v => v.didCommitment);

  // Build Merkle tree
  const tree = new MerkleTree(leaves);
  await tree.buildTree();

  const root = tree.getRoot();
  console.log(`\nMerkle Root: ${root}`);

  // Generate proofs for all voters
  const proofs = {};
  for (let i = 0; i < voters.length; i++) {
    const proof = tree.getProof(i);
    proofs[voters[i].didCommitment] = {
      index: i,
      weight: voters[i].weight,
      proof,
    };
  }

  // Save results
  const output = {
    root,
    totalVoters: voters.length,
    proofs,
  };

  fs.writeFileSync("merkle-tree.json", JSON.stringify(output, null, 2));
  console.log("\nMerkle tree and proofs saved to merkle-tree.json");
  console.log(`\nTo create snapshot on-chain, run:`);
  console.log(`cast send $VOTER_REGISTRY "createSnapshot(bytes32,uint256)" ${root} ${voters.length}`);
}

main().catch(console.error);
