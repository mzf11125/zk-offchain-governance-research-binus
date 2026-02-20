import { ethers } from "ethers";

interface ProofData {
  pi_a: [string, string];
  pi_b: [[string, string], [string, string]];
  pi_c: [string, string];
}

interface SubmissionResult {
  txHash: string;
  gasUsed: string;
  success: boolean;
}

export class OnChainSubmitter {
  private provider: ethers.Provider;
  private wallet: ethers.Wallet;
  private proofVerifierContract: ethers.Contract;

  constructor(
    rpcUrl: string,
    privateKey: string,
    proofVerifierAddress: string,
    proofVerifierABI: any[]
  ) {
    this.provider = new ethers.JsonRpcProvider(rpcUrl);
    this.wallet = new ethers.Wallet(privateKey, this.provider);
    this.proofVerifierContract = new ethers.Contract(
      proofVerifierAddress,
      proofVerifierABI,
      this.wallet
    );
  }

  /**
   * Submit master proof to governance contract
   */
  async submitProof(
    proposalId: number,
    proof: ProofData,
    publicSignals: string[]
  ): Promise<SubmissionResult> {
    try {
      // Estimate gas
      const gasEstimate = await this.proofVerifierContract.verifyAndSubmit.estimateGas(
        proposalId,
        proof.pi_a,
        proof.pi_b,
        proof.pi_c,
        publicSignals
      );

      console.log(`Estimated gas: ${gasEstimate.toString()}`);

      // Submit transaction with retry logic
      const tx = await this.submitWithRetry(
        proposalId,
        proof,
        publicSignals,
        gasEstimate
      );

      const receipt = await tx.wait();

      return {
        txHash: receipt.hash,
        gasUsed: receipt.gasUsed.toString(),
        success: receipt.status === 1,
      };
    } catch (error: any) {
      console.error("Submission failed:", error);
      throw error;
    }
  }

  /**
   * Submit with retry logic
   */
  private async submitWithRetry(
    proposalId: number,
    proof: ProofData,
    publicSignals: string[],
    gasEstimate: bigint,
    maxRetries: number = 3
  ): Promise<ethers.ContractTransactionResponse> {
    let lastError: any;

    for (let i = 0; i < maxRetries; i++) {
      try {
        const tx = await this.proofVerifierContract.verifyAndSubmit(
          proposalId,
          proof.pi_a,
          proof.pi_b,
          proof.pi_c,
          publicSignals,
          {
            gasLimit: gasEstimate * BigInt(120) / BigInt(100), // 20% buffer
          }
        );

        return tx;
      } catch (error: any) {
        lastError = error;
        console.log(`Attempt ${i + 1} failed, retrying...`);
        await new Promise((resolve) => setTimeout(resolve, 2000 * (i + 1)));
      }
    }

    throw lastError;
  }

  /**
   * Monitor proposal state
   */
  async monitorProposal(
    proposalId: number,
    governanceCoreAddress: string,
    governanceCoreABI: any[]
  ): Promise<void> {
    const governanceContract = new ethers.Contract(
      governanceCoreAddress,
      governanceCoreABI,
      this.provider
    );

    console.log(`Monitoring proposal ${proposalId}...`);

    // Listen for state changes
    governanceContract.on(
      "ProposalStateChanged",
      (id: bigint, newState: number) => {
        if (id === BigInt(proposalId)) {
          const states = [
            "Pending",
            "Active",
            "Succeeded",
            "Defeated",
            "Executed",
            "Cancelled",
          ];
          console.log(`Proposal ${proposalId} state changed to: ${states[newState]}`);
        }
      }
    );

    // Listen for execution
    governanceContract.on("ProposalExecuted", (id: bigint) => {
      if (id === BigInt(proposalId)) {
        console.log(`Proposal ${proposalId} executed successfully!`);
      }
    });
  }

  /**
   * Get proposal status
   */
  async getProposalStatus(
    proposalId: number,
    governanceCoreAddress: string,
    governanceCoreABI: any[]
  ): Promise<any> {
    const governanceContract = new ethers.Contract(
      governanceCoreAddress,
      governanceCoreABI,
      this.provider
    );

    const proposal = await governanceContract.getProposal(proposalId);

    return {
      id: proposal.id.toString(),
      proposer: proposal.proposer,
      description: proposal.description,
      state: proposal.state,
      snapshotId: proposal.snapshotId.toString(),
      startTime: new Date(Number(proposal.startTime) * 1000).toISOString(),
      endTime: new Date(Number(proposal.endTime) * 1000).toISOString(),
      quorumThreshold: proposal.quorumThreshold.toString(),
      approvalThreshold: proposal.approvalThreshold.toString(),
      proofSubmitted: proposal.proofSubmitted,
    };
  }
}
