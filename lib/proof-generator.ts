import { buildPoseidon } from "circomlibjs";
import * as snarkjs from "snarkjs";

export interface VerifiableCredential {
  issuer: string;
  subject: string;
  claim: number;
  issuanceDate: number;
  expirationDate: number;
  signature: {
    r8x: string;
    r8y: string;
    s: string;
  };
}

export interface VoteInput {
  proposalId: number;
  voteChoice: 0 | 1 | 2; // 0=abstain, 1=yes, 2=no
  privateKey: string;
  vc: VerifiableCredential;
  merkleProof: {
    root: string;
    pathElements: string[];
    pathIndices: number[];
  };
}

export class ProofGenerator {
  private poseidon: any;
  private wasmPath: string;
  private zkeyPath: string;

  constructor(wasmPath: string, zkeyPath: string) {
    this.wasmPath = wasmPath;
    this.zkeyPath = zkeyPath;
  }

  async initialize() {
    this.poseidon = await buildPoseidon();
  }

  /**
   * Generate VC commitment
   */
  generateVCCommitment(vc: VerifiableCredential): string {
    const hash = this.poseidon([
      BigInt(vc.issuer),
      BigInt(vc.subject),
      BigInt(vc.claim),
      BigInt(vc.issuanceDate),
      BigInt(vc.expirationDate),
    ]);
    return this.poseidon.F.toString(hash);
  }

  /**
   * Generate nullifier for a vote
   */
  generateNullifier(privateKey: string, proposalId: number): string {
    const hash = this.poseidon([BigInt(privateKey), BigInt(proposalId)]);
    return this.poseidon.F.toString(hash);
  }

  /**
   * Generate DID commitment
   */
  generateDIDCommitment(did: string, publicKey: string): string {
    const hash = this.poseidon([BigInt(did), BigInt(publicKey)]);
    return this.poseidon.F.toString(hash);
  }

  /**
   * Derive public key from private key
   */
  derivePublicKey(privateKey: string): string {
    const hash = this.poseidon([BigInt(privateKey)]);
    return this.poseidon.F.toString(hash);
  }

  /**
   * Generate vote proof
   */
  async generateVoteProof(input: VoteInput): Promise<{
    proof: any;
    publicSignals: string[];
    nullifier: string;
  }> {
    const publicKey = this.derivePublicKey(input.privateKey);
    const didCommitment = this.generateDIDCommitment(
      input.vc.subject,
      publicKey
    );
    const nullifier = this.generateNullifier(input.privateKey, input.proposalId);

    const circuitInput = {
      voterPrivateKey: input.privateKey,
      voterDIDCommitment: didCommitment,
      voteChoice: input.voteChoice,
      votingWeight: input.vc.claim,
      vcIssuer: input.vc.issuer,
      vcSubject: input.vc.subject,
      vcClaim: input.vc.claim,
      vcIssuanceDate: input.vc.issuanceDate,
      vcExpirationDate: input.vc.expirationDate,
      merklePathElements: input.merkleProof.pathElements,
      merklePathIndices: input.merkleProof.pathIndices,
      proposalID: input.proposalId,
      merkleRoot: input.merkleProof.root,
      trustedIssuerHash: this.poseidon.F.toString(
        this.poseidon([BigInt(input.vc.issuer)])
      ),
      currentTimestamp: Math.floor(Date.now() / 1000),
      minVotingWeight: 1,
    };

    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      circuitInput,
      this.wasmPath,
      this.zkeyPath
    );

    return {
      proof,
      publicSignals,
      nullifier,
    };
  }

  /**
   * Export proof in format compatible with aggregator
   */
  exportProof(proof: any, publicSignals: string[], nullifier: string) {
    return {
      proof: {
        pi_a: proof.pi_a.slice(0, 2),
        pi_b: proof.pi_b.map((row: any) => row.slice(0, 2)),
        pi_c: proof.pi_c.slice(0, 2),
      },
      publicSignals,
      nullifier,
      timestamp: Date.now(),
    };
  }
}
