import express from "express";
import { create } from "ipfs-http-client";
import * as snarkjs from "snarkjs";
import { buildPoseidon } from "circomlibjs";

interface VoteProof {
  proof: any;
  publicSignals: string[];
  nullifier: string;
  timestamp: number;
}

interface AggregationResult {
  masterProof: any;
  publicSignals: string[];
  ipfsCID: string;
  totalYes: number;
  totalNo: number;
  totalAbstain: number;
  meetsQuorum: boolean;
  meetsApproval: boolean;
}

export class AggregatorService {
  private app: express.Application;
  private ipfs: any;
  private voteProofs: Map<number, VoteProof[]>; // proposalId => proofs
  private batchSize: number;
  private aggregationWasmPath: string;
  private aggregationZkeyPath: string;

  constructor(
    port: number,
    ipfsUrl: string,
    batchSize: number,
    aggregationWasmPath: string,
    aggregationZkeyPath: string
  ) {
    this.app = express();
    this.app.use(express.json());
    this.ipfs = create({ url: ipfsUrl });
    this.voteProofs = new Map();
    this.batchSize = batchSize;
    this.aggregationWasmPath = aggregationWasmPath;
    this.aggregationZkeyPath = aggregationZkeyPath;

    this.setupRoutes();
  }

  private setupRoutes() {
    // Submit vote proof
    this.app.post("/api/vote", async (req, res) => {
      try {
        const { proposalId, proof, publicSignals, nullifier } = req.body;

        // Validate proof locally
        const isValid = await this.validateProof(proof, publicSignals);
        if (!isValid) {
          return res.status(400).json({ error: "Invalid proof" });
        }

        // Store proof
        const voteProof: VoteProof = {
          proof,
          publicSignals,
          nullifier,
          timestamp: Date.now(),
        };

        if (!this.voteProofs.has(proposalId)) {
          this.voteProofs.set(proposalId, []);
        }
        this.voteProofs.get(proposalId)!.push(voteProof);

        // Store on IPFS
        const ipfsCID = await this.storeOnIPFS(voteProof);

        res.json({
          success: true,
          ipfsCID,
          proofCount: this.voteProofs.get(proposalId)!.length,
        });
      } catch (error: any) {
        res.status(500).json({ error: error.message });
      }
    });

    // Trigger aggregation
    this.app.post("/api/aggregate/:proposalId", async (req, res) => {
      try {
        const proposalId = parseInt(req.params.proposalId);
        const { quorumThreshold, approvalThreshold } = req.body;

        const result = await this.aggregateProofs(
          proposalId,
          quorumThreshold,
          approvalThreshold
        );

        res.json(result);
      } catch (error: any) {
        res.status(500).json({ error: error.message });
      }
    });

    // Get proposal vote status
    this.app.get("/api/proposal/:proposalId", (req, res) => {
      const proposalId = parseInt(req.params.proposalId);
      const proofs = this.voteProofs.get(proposalId) || [];

      res.json({
        proposalId,
        voteCount: proofs.length,
        proofs: proofs.map((p) => ({
          nullifier: p.nullifier,
          timestamp: p.timestamp,
        })),
      });
    });
  }

  private async validateProof(proof: any, publicSignals: string[]): Promise<boolean> {
    // In production, verify against vote generation circuit verifier
    // For now, basic validation
    return proof && publicSignals && publicSignals.length > 0;
  }

  private async storeOnIPFS(data: any): Promise<string> {
    const result = await this.ipfs.add(JSON.stringify(data));
    return result.path;
  }

  private async aggregateProofs(
    proposalId: number,
    quorumThreshold: number,
    approvalThreshold: number
  ): Promise<AggregationResult> {
    const proofs = this.voteProofs.get(proposalId);
    if (!proofs || proofs.length === 0) {
      throw new Error("No proofs to aggregate");
    }

    // Extract vote data
    const nullifiers = proofs.map((p) => p.nullifier);
    const voteChoices = proofs.map((p) => parseInt(p.publicSignals[0])); // Assuming first signal is vote choice
    const votingWeights = proofs.map((p) => parseInt(p.publicSignals[1])); // Assuming second signal is weight

    // Calculate tallies
    let totalYes = 0;
    let totalNo = 0;
    let totalAbstain = 0;

    for (let i = 0; i < voteChoices.length; i++) {
      const weight = votingWeights[i];
      if (voteChoices[i] === 1) totalYes += weight;
      else if (voteChoices[i] === 2) totalNo += weight;
      else totalAbstain += weight;
    }

    const totalWeight = totalYes + totalNo + totalAbstain;
    const meetsQuorum = totalWeight >= quorumThreshold;
    const meetsApproval =
      totalYes + totalNo > 0
        ? (totalYes * 100) / (totalYes + totalNo) >= approvalThreshold
        : false;

    // Generate aggregation proof
    const circuitInput = {
      nullifiers: nullifiers.slice(0, this.batchSize),
      voteChoices: voteChoices.slice(0, this.batchSize),
      votingWeights: votingWeights.slice(0, this.batchSize),
      proposalID: proposalId,
      merkleRoot: "0", // From proposal
      quorumThreshold,
      approvalThreshold,
    };

    const { proof, publicSignals } = await snarkjs.groth16.fullProve(
      circuitInput,
      this.aggregationWasmPath,
      this.aggregationZkeyPath
    );

    // Store aggregation result on IPFS
    const aggregationData = {
      proposalId,
      proofs: proofs.map((p) => p.nullifier),
      totalYes,
      totalNo,
      totalAbstain,
      totalWeight,
      meetsQuorum,
      meetsApproval,
      timestamp: Date.now(),
    };

    const ipfsCID = await this.storeOnIPFS(aggregationData);

    return {
      masterProof: proof,
      publicSignals,
      ipfsCID,
      totalYes,
      totalNo,
      totalAbstain,
      meetsQuorum,
      meetsApproval,
    };
  }

  start(port: number) {
    this.app.listen(port, () => {
      console.log(`Aggregator service running on port ${port}`);
    });
  }
}
