# ZK-Backed Off-Chain Governance System

## 🎯 Implementation Complete

This repository contains a complete implementation of a zero-knowledge proof framework for privacy-preserving off-chain governance with trustless on-chain execution.

## 📊 Project Status

```
Phase 1: Core Cryptographic Foundation    ✅ 100% Complete
├── VC Verification Circuit               ✅ Done
├── Vote Generation Circuit               ✅ Done
├── Proof Aggregation Circuit             ✅ Done
└── Trusted Setup Scripts                 ✅ Done

Phase 2: Smart Contract Infrastructure    ✅ 100% Complete
├── Voter Registry Contract               ✅ Done
├── Governance Core Contract              ✅ Done
├── Proof Verification Contract           ✅ Done
└── Execution Modules                     ✅ Done

Phase 3: Off-Chain Infrastructure         ✅ 100% Complete
├── Proof Generation Library              ✅ Done
├── Aggregator Service                    ✅ Done
├── On-Chain Submitter                    ✅ Done
└── Integration Tests                     ✅ Done
```

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Off-Chain Layer                          │
├─────────────────────────────────────────────────────────────┤
│  Voter (DID + VC)                                           │
│       ↓                                                      │
│  Generate Vote Proof (ZK Circuit)                           │
│       ↓                                                      │
│  Submit to Aggregator Service                               │
│       ↓                                                      │
│  Store on IPFS (Audit Trail)                                │
│       ↓                                                      │
│  Batch & Aggregate Proofs                                   │
│       ↓                                                      │
│  Generate Master Proof                                      │
└─────────────────────────────────────────────────────────────┘
                         ↓
┌─────────────────────────────────────────────────────────────┐
│                     On-Chain Layer                           │
├─────────────────────────────────────────────────────────────┤
│  Submit Master Proof                                        │
│       ↓                                                      │
│  Verify Groth16 Proof (ProofVerifier)                      │
│       ↓                                                      │
│  Check Nullifiers (No Double Voting)                        │
│       ↓                                                      │
│  Update Proposal State (GovernanceCore)                     │
│       ↓                                                      │
│  Execute Proposal (After Time-Lock)                         │
└─────────────────────────────────────────────────────────────┘
```

## 🚀 Quick Start

```bash
# 1. Install dependencies
npm install

# 2. Compile circuits (requires Circom 2.1.6+)
npm run compile:circuits

# 3. Run trusted setup
npm run setup:trusted

# 4. Compile contracts
npm run compile:contracts

# 5. Run tests
npm run test:circuits
npm run test:contracts
```

## 📁 Repository Structure

```
zk-offchain-governance-research-binus/
│
├── circuits/                    # ZK Circuits (Circom)
│   ├── vc_verification.circom   # VC verification circuit
│   ├── vote_generation.circom   # Vote + nullifier circuit
│   ├── vote_aggregation.circom  # Proof aggregation circuit
│   ├── compile.sh               # Compilation script
│   ├── trusted-setup.sh         # Groth16 setup
│   └── test.js                  # Circuit tests
│
├── contracts/                   # Smart Contracts (Solidity)
│   ├── src/
│   │   ├── VoterRegistry.sol    # DID-based voter registry
│   │   ├── GovernanceCore.sol   # Proposal management
│   │   ├── ProofVerifier.sol    # Groth16 verification
│   │   └── Executors.sol        # Execution modules
│   ├── test/
│   │   └── Governance.t.sol     # Contract tests
│   └── script/
│       └── Deploy.s.sol         # Deployment script
│
├── lib/                         # Off-Chain Libraries (TypeScript)
│   ├── proof-generator.ts       # Client-side proof generation
│   ├── aggregator-service.ts    # Vote aggregation service
│   └── onchain-submitter.ts     # On-chain submission
│
├── scripts/                     # Utility Scripts
│   ├── generate-merkle-tree.js  # Merkle tree generation
│   └── voters.example.json      # Example voter data
│
├── docs/                        # Documentation
│   ├── ARCHITECTURE.md          # System architecture
│   └── SETUP.md                 # Setup guide
│
├── IMPLEMENTATION.md            # Implementation summary
├── README.md                    # This file
└── package.json                 # Dependencies
```

## 🔑 Key Features

### Privacy & Security
- ✅ **Full Voter Anonymity**: No linkage between DID and vote choice
- ✅ **Nullifier-Based Double-Vote Prevention**: Cryptographically enforced
- ✅ **Merkle Membership Proofs**: Verify eligibility without revealing identity
- ✅ **Groth16 Proofs**: Smallest proofs (~200 bytes), constant verification

### Scalability
- ✅ **Off-Chain Voting**: Zero gas costs for voters
- ✅ **Constant Verification Cost**: ~250-300k gas regardless of voter count
- ✅ **Batch Aggregation**: 10 votes per batch (extensible)
- ✅ **1M Voter Support**: 20-level Merkle tree

### Governance
- ✅ **Configurable Thresholds**: Quorum and approval percentages
- ✅ **Governance-Adjustable**: DAO can update parameters
- ✅ **Time-Lock Mechanism**: Execution delay for security
- ✅ **General-Purpose Execution**: Treasury, parameters, upgrades

### Chain-Agnostic
- ✅ **EVM Compatible**: Deploy on any EVM chain
- ✅ **No Chain-Specific Code**: Abstract interfaces
- ✅ **Ethereum First**: Optimized for mainnet

## 📊 Performance Metrics

| Metric | Value |
|--------|-------|
| Client Proof Generation | 5-10 seconds |
| Aggregation (10 votes) | 30-60 seconds |
| On-Chain Verification | ~250-300k gas |
| Voter Registration | ~50k gas |
| Proposal Creation | ~150k gas |
| Supported Voters | 1,000,000 |

## 🔬 Technical Specifications

### Circuit Constraints
- **VC Verification**: ~5,000 constraints
- **Vote Generation**: ~15,000 constraints
- **Vote Aggregation**: ~20,000 constraints

### Proof System
- **Type**: Groth16
- **Proof Size**: ~200 bytes
- **Verification**: Constant time O(1)
- **Trusted Setup**: Required (Powers of Tau)

### Smart Contracts
- **Language**: Solidity 0.8.20
- **Framework**: Foundry
- **Gas Optimization**: Minimal storage, efficient verification

## 📚 Documentation

- **[ARCHITECTURE.md](docs/ARCHITECTURE.md)**: Detailed system architecture
- **[SETUP.md](docs/SETUP.md)**: Setup and deployment guide
- **[IMPLEMENTATION.md](IMPLEMENTATION.md)**: Implementation summary

## 🧪 Testing

```bash
# Test circuits
npm run test:circuits

# Test contracts
cd contracts && forge test -vv

# Test specific contract
forge test --match-test testRegisterVoter -vv
```

## 🚢 Deployment

### Local Testnet
```bash
# Terminal 1: Start Anvil
anvil

# Terminal 2: Deploy
cd contracts
forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast
```

### Ethereum Sepolia
```bash
export PRIVATE_KEY=your_private_key
export RPC_URL=https://sepolia.infura.io/v3/your_key

cd contracts
forge script script/Deploy.s.sol --rpc-url $RPC_URL --broadcast --verify
```

## 🔐 Security Considerations

### Implemented
- ✅ Nullifier-based double-vote prevention
- ✅ Merkle membership proofs
- ✅ Time-lock for execution
- ✅ Access control on admin functions

### Production Requirements
- ⚠️ Multi-party trusted setup ceremony
- ⚠️ Circuit security audit
- ⚠️ Smart contract audit
- ⚠️ Cryptographic review

## 🎓 Research Paper

This implementation is based on the paper:
**"A ZK-Backed Framework for Verifiable and Privacy-Preserving Off-Chain Governance Execution"**

### Key Contributions
1. Privacy-preserving off-chain voting with on-chain execution
2. Nullifier scheme for double-vote prevention
3. Recursive proof aggregation for scalability
4. DID-based voter eligibility with W3C VCs
5. Chain-agnostic smart contract design

## 🤝 Contributing

This is a research implementation. For production use:
1. Conduct security audits
2. Perform multi-party trusted setup
3. Test extensively on testnets
4. Optimize for your use case

## 📄 License

MIT

## 🔗 References

- [Semaphore](https://semaphore.appliedzkp.org/) - Anonymous signaling
- [MACI](https://maci.pse.dev/) - Anti-collusion infrastructure
- [Circom](https://docs.circom.io/) - Circuit compiler
- [Groth16](https://eprint.iacr.org/2016/260) - Proof system
- [W3C VCs](https://www.w3.org/TR/vc-data-model/) - Verifiable Credentials

## 📧 Contact

For questions or collaboration:
- Open an issue on GitHub
- Review the documentation in `/docs`

---

**Built with ❤️ for decentralized governance**
