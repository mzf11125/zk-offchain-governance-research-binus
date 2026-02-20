# ZK-Backed Off-Chain Governance - Setup Guide

## Prerequisites

- Node.js v18+
- Circom 2.1.6+
- Foundry (forge, cast)
- IPFS node (local or Infura)

## Installation

### 1. Install Dependencies

```bash
npm install
```

### 2. Install Circom

```bash
# Linux/macOS
curl -sSL https://github.com/iden3/circom/releases/download/v2.1.6/circom-linux-amd64 -o /usr/local/bin/circom
chmod +x /usr/local/bin/circom

# Or build from source
git clone https://github.com/iden3/circom.git
cd circom
cargo build --release
cargo install --path circom
```

### 3. Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

## Circuit Setup

### 1. Compile Circuits

```bash
cd circuits
./compile.sh
```

This generates:
- `build/*.r1cs` - R1CS constraint systems
- `build/*_js/*.wasm` - WASM executables for witness generation
- `build/*.sym` - Symbol files for debugging

### 2. Run Trusted Setup

```bash
cd circuits
./trusted-setup.sh
```

This performs:
- Downloads Powers of Tau ceremony file (if not exists)
- Generates proving/verification keys for each circuit
- Exports Solidity verifier contracts to `contracts/src/`

**Note**: For production, participate in a multi-party trusted setup ceremony.

### 3. Test Circuits

```bash
npm run test:circuits
```

## Smart Contract Setup

### 1. Compile Contracts

```bash
cd contracts
forge build
```

### 2. Run Tests

```bash
forge test -vv
```

### 3. Deploy to Local Network

```bash
# Terminal 1: Start local node
anvil

# Terminal 2: Deploy contracts
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast
```

### 4. Deploy to Testnet (Sepolia)

```bash
# Set environment variables
export PRIVATE_KEY=your_private_key
export RPC_URL=https://sepolia.infura.io/v3/your_key

# Deploy
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast --verify
```

## Off-Chain Infrastructure Setup

### 1. Start IPFS Node

```bash
# Local IPFS
ipfs daemon

# Or use Infura IPFS
# Set IPFS_URL=https://ipfs.infura.io:5001
```

### 2. Configure Aggregator Service

Create `lib/config.json`:

```json
{
  "port": 3000,
  "ipfsUrl": "http://localhost:5001",
  "batchSize": 10,
  "aggregationWasmPath": "../circuits/build/vote_aggregation_js/vote_aggregation.wasm",
  "aggregationZkeyPath": "../circuits/build/vote_aggregation_final.zkey"
}
```

### 3. Start Aggregator Service

```bash
cd lib
npm run start:aggregator
```

### 4. Configure On-Chain Submitter

Create `lib/submitter-config.json`:

```json
{
  "rpcUrl": "http://localhost:8545",
  "privateKey": "0x...",
  "proofVerifierAddress": "0x...",
  "governanceCoreAddress": "0x..."
}
```

## Usage Example

### 1. Register Voters

```bash
# Using cast
cast send $VOTER_REGISTRY "registerVoter(bytes32,uint256)" \
  0x1234... 100 \
  --rpc-url $RPC_URL \
  --private-key $ADMIN_KEY
```

### 2. Create Snapshot

```bash
# Generate Merkle tree off-chain (see scripts/generate-merkle-tree.js)
node scripts/generate-merkle-tree.js

# Create snapshot on-chain
cast send $VOTER_REGISTRY "createSnapshot(bytes32,uint256)" \
  $MERKLE_ROOT 100 \
  --rpc-url $RPC_URL \
  --private-key $ADMIN_KEY
```

### 3. Create Proposal

```bash
cast send $GOVERNANCE_CORE "createProposal(string,address[],uint256[],bytes[],uint256,uint256)" \
  "Transfer 1 ETH" \
  "[$TREASURY_EXECUTOR]" \
  "[0]" \
  "[$(cast abi-encode 'f(address,uint256,address)' $RECIPIENT 1000000000000000000 0x0000000000000000000000000000000000000000)]" \
  1000 \
  51 \
  --rpc-url $RPC_URL \
  --private-key $PROPOSER_KEY
```

### 4. Generate Vote Proof (Client-Side)

```typescript
import { ProofGenerator } from "./lib/proof-generator";

const generator = new ProofGenerator(
  "circuits/build/vote_generation_js/vote_generation.wasm",
  "circuits/build/vote_generation_final.zkey"
);

await generator.initialize();

const voteInput = {
  proposalId: 0,
  voteChoice: 1, // Yes
  privateKey: "123456789",
  vc: {
    issuer: "12345",
    subject: "67890",
    claim: 100,
    issuanceDate: 1700000000,
    expirationDate: 1800000000,
    signature: { r8x: "0", r8y: "0", s: "0" },
  },
  merkleProof: {
    root: "0x...",
    pathElements: [...],
    pathIndices: [...],
  },
};

const { proof, publicSignals, nullifier } = await generator.generateVoteProof(voteInput);
const exportedProof = generator.exportProof(proof, publicSignals, nullifier);

// Submit to aggregator
await fetch("http://localhost:3000/api/vote", {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify({
    proposalId: 0,
    ...exportedProof,
  }),
});
```

### 5. Trigger Aggregation

```bash
curl -X POST http://localhost:3000/api/aggregate/0 \
  -H "Content-Type: application/json" \
  -d '{"quorumThreshold": 1000, "approvalThreshold": 51}'
```

### 6. Submit Proof On-Chain

```typescript
import { OnChainSubmitter } from "./lib/onchain-submitter";

const submitter = new OnChainSubmitter(
  "http://localhost:8545",
  "0x...",
  "0x...", // ProofVerifier address
  [...] // ABI
);

const result = await submitter.submitProof(
  0, // proposalId
  masterProof,
  publicSignals
);

console.log("Transaction hash:", result.txHash);
console.log("Gas used:", result.gasUsed);
```

### 7. Execute Proposal

```bash
# Wait for time-lock to expire
cast send $GOVERNANCE_CORE "executeProposal(uint256)" 0 \
  --rpc-url $RPC_URL \
  --private-key $ANY_KEY
```

## Troubleshooting

### Circuit Compilation Errors

- Ensure Circom 2.1.6+ is installed
- Check circomlib is in node_modules
- Verify circuit syntax (no trailing commas, proper semicolons)

### Trusted Setup Fails

- Ensure sufficient disk space (~2GB for Powers of Tau)
- Check snarkjs is installed globally: `npm install -g snarkjs`
- Verify R1CS files exist in build/

### Contract Deployment Fails

- Check RPC URL is correct
- Ensure sufficient ETH for gas
- Verify private key has correct format (0x prefix)

### Proof Generation Slow

- Use WASM backend (faster than pure JS)
- Reduce circuit constraints if possible
- Consider using GPU acceleration (experimental)

### Aggregator Service Errors

- Verify IPFS node is running
- Check port 3000 is not in use
- Ensure circuit files exist at specified paths

## Next Steps

1. Review [ARCHITECTURE.md](./ARCHITECTURE.md) for system design
2. See [TESTING.md](./TESTING.md) for comprehensive testing guide
3. Check [SECURITY.md](./SECURITY.md) for security considerations
4. Read [API.md](./API.md) for API documentation
