# ZK-Backed Off-Chain Governance System - Architecture

## Overview

This system enables private, scalable off-chain voting with trustless on-chain execution using zero-knowledge proofs.

## Core Components

### 1. Circom Circuits

#### VC Verification Circuit (`vc_verification.circom`)
- **Purpose**: Proves holder possesses valid W3C Verifiable Credential without revealing credential data
- **Inputs**:
  - Private: VC attributes (issuer, subject, claim, dates, signature)
  - Public: Trusted issuer hash, current timestamp, minimum voting weight
- **Outputs**: VC commitment, validity flag
- **Constraints**: ~5,000 (estimated)

#### Vote Generation Circuit (`vote_generation.circom`)
- **Purpose**: Proves vote validity, generates nullifier, hides voter identity
- **Inputs**:
  - Private: Voter private key, DID commitment, vote choice, VC data, Merkle proof
  - Public: Proposal ID, Merkle root, trusted issuer, timestamp
- **Outputs**: Nullifier, vote choice, voting weight
- **Constraints**: ~15,000 (estimated)
- **Merkle Tree Depth**: 20 levels (supports 1M voters)

#### Vote Aggregation Circuit (`vote_aggregation.circom`)
- **Purpose**: Combines multiple vote proofs into single master proof with tallies
- **Inputs**:
  - Private: Nullifiers, vote choices, voting weights (batch of 10)
  - Public: Proposal ID, Merkle root, quorum threshold, approval threshold
- **Outputs**: Total yes/no/abstain weights, quorum/approval flags
- **Constraints**: ~20,000 (estimated)

### 2. Smart Contracts

#### VoterRegistry.sol
- **Purpose**: Manages DID-based voter eligibility with Merkle snapshots
- **Key Functions**:
  - `registerVoter()`: Register single voter with DID commitment
  - `registerVotersBatch()`: Batch register voters
  - `createSnapshot()`: Create Merkle root snapshot for proposal
  - `getSnapshot()`: Retrieve snapshot details
- **Storage**: ~100 gas per voter registration

#### GovernanceCore.sol
- **Purpose**: Proposal lifecycle management with configurable thresholds
- **Key Functions**:
  - `createProposal()`: Create new proposal with custom thresholds
  - `submitProof()`: Submit aggregated proof (called by verifier)
  - `executeProposal()`: Execute succeeded proposal after time-lock
  - `updateThresholds()`: Update default quorum/approval thresholds
- **Proposal States**: Pending → Active → Succeeded/Defeated → Executed

#### ProofVerifier.sol
- **Purpose**: Integrates Groth16 verifier and tracks nullifiers
- **Key Functions**:
  - `verifyAndSubmit()`: Verify proof and submit to governance
- **Gas Cost**: ~250-300k gas per verification (Groth16)

#### Executors.sol
- **Purpose**: Pluggable execution modules
- **Modules**:
  - `TreasuryExecutor`: ETH/ERC20 transfers
  - `ParameterExecutor`: Contract parameter updates
  - `UpgradeExecutor`: Proxy contract upgrades

### 3. Off-Chain Infrastructure

#### Proof Generator Library (`proof-generator.ts`)
- **Purpose**: Client-side proof generation for voters
- **Key Functions**:
  - `generateVoteProof()`: Generate ZK proof for vote
  - `generateNullifier()`: Compute nullifier from private key + proposal ID
  - `generateVCCommitment()`: Compute VC commitment
- **Performance**: ~5-10 seconds proof generation (browser/Node.js)

#### Aggregator Service (`aggregator-service.ts`)
- **Purpose**: Collects vote proofs, validates, batches, generates master proof
- **Endpoints**:
  - `POST /api/vote`: Submit vote proof
  - `POST /api/aggregate/:proposalId`: Trigger aggregation
  - `GET /api/proposal/:proposalId`: Get vote status
- **Storage**: IPFS for audit trail
- **Batching**: Time-based or count-based triggers

#### On-Chain Submitter (`onchain-submitter.ts`)
- **Purpose**: Submits master proofs to governance contract
- **Features**:
  - Gas estimation and optimization
  - Retry logic on failures
  - Proposal state monitoring
  - Event notifications

## Cryptographic Primitives

### Nullifier Scheme
```
nullifier = Poseidon(voterPrivateKey, proposalID)
```
- Prevents double-voting
- Unique per voter per proposal
- Cannot be linked to voter identity

### DID Commitment
```
didCommitment = Poseidon(DID, publicKey)
```
- Stored in voter registry
- Used for Merkle tree membership proof

### VC Commitment
```
vcCommitment = Poseidon(issuer, subject, claim, issuanceDate, expirationDate)
```
- Proves VC ownership without revealing data
- Verified in circuit

### Merkle Membership Proof
- Proves voter is in registry snapshot
- 20-level tree supports 1M voters
- Path elements and indices provided privately

## Workflow

### 1. Setup Phase
1. Deploy contracts (VoterRegistry, GovernanceCore, Executors)
2. Register voters with DID commitments
3. Compile circuits and run trusted setup
4. Deploy Groth16 verifier contracts
5. Start aggregator service

### 2. Proposal Creation
1. Proposer calls `createProposal()` on GovernanceCore
2. Contract creates snapshot via VoterRegistry
3. Proposal enters Active state
4. Voting period begins

### 3. Off-Chain Voting
1. Voter generates proof using ProofGenerator library
   - Inputs: Private key, VC, vote choice, Merkle proof
   - Outputs: Proof, nullifier, public signals
2. Voter submits proof to aggregator service
3. Aggregator validates proof locally
4. Aggregator stores proof on IPFS
5. Aggregator tracks vote count

### 4. Proof Aggregation
1. Aggregator batches vote proofs (e.g., 10 votes)
2. Aggregator generates master proof using aggregation circuit
3. Master proof attests:
   - All individual proofs valid
   - All nullifiers unique
   - Vote tallies correct
   - Quorum/approval thresholds met
4. Aggregator stores aggregation result on IPFS

### 5. On-Chain Submission
1. Submitter calls `verifyAndSubmit()` on ProofVerifier
2. Contract verifies Groth16 proof
3. Contract checks nullifiers not used
4. Contract updates proposal state (Succeeded/Defeated)
5. Contract marks nullifiers as used

### 6. Execution
1. After time-lock delay, anyone can call `executeProposal()`
2. Contract executes proposal actions via executor modules
3. Proposal enters Executed state

## Security Considerations

### Privacy Guarantees
- **Voter Anonymity**: No linkage between DID and vote choice
- **Vote Secrecy**: Vote choice hidden in ZK proof
- **Participation Privacy**: Only aggregated results revealed

### Attack Vectors
- **Double Voting**: Prevented by nullifier tracking
- **Sybil Attack**: Mitigated by DID-based registration
- **Front-Running**: Not applicable (off-chain voting)
- **Proof Forgery**: Prevented by Groth16 soundness

### Trust Assumptions
- **Trusted Setup**: Groth16 requires trusted ceremony (use existing Powers of Tau)
- **Aggregator**: Centralized but auditable via IPFS
- **VC Issuer**: Must trust issuer for voter eligibility

## Performance Metrics

### On-Chain Costs (Ethereum Mainnet)
- Voter registration: ~50k gas
- Proposal creation: ~150k gas
- Proof verification: ~250-300k gas (constant, regardless of voter count)
- Proposal execution: Variable (depends on actions)

### Off-Chain Performance
- Client proof generation: 5-10 seconds
- Aggregation (10 votes): 30-60 seconds
- IPFS storage: <1 second per proof

### Scalability
- Voters per proposal: 1M (20-level Merkle tree)
- Votes per batch: 10 (configurable)
- Batches per proposal: Unlimited
- Verification cost: Constant (O(1))

## Future Enhancements

1. **Recursive Aggregation**: Implement true recursive SNARK verification for unlimited batch sizes
2. **MACI Integration**: Add anti-coercion mechanisms
3. **Multi-Chain Support**: Deploy on L2s and other EVM chains
4. **Mobile Proving**: Optimize circuits for mobile devices
5. **Decentralized Aggregation**: Replace centralized aggregator with decentralized network
6. **Advanced VC Support**: Support multiple VC types and issuers
7. **Quadratic Voting**: Implement quadratic voting with ZK proofs
8. **Delegation**: Add vote delegation with privacy preservation
