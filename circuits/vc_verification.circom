pragma circom 2.1.6;

include "../node_modules/circomlib/circuits/poseidon.circom";
include "../node_modules/circomlib/circuits/comparators.circom";
include "../node_modules/circomlib/circuits/eddsamimc.circom";

// VC Verification Circuit
// Proves holder possesses valid W3C VC without revealing credential data
template VCVerification() {
    // Private inputs
    signal input vcIssuer;           // Issuer DID hash
    signal input vcSubject;          // Subject DID hash
    signal input vcClaim;            // Governance claim (e.g., voting weight)
    signal input vcIssuanceDate;     // Issuance timestamp
    signal input vcExpirationDate;   // Expiration timestamp
    signal input vcSignatureR8x;     // EdDSA signature R8.x
    signal input vcSignatureR8y;     // EdDSA signature R8.y
    signal input vcSignatureS;       // EdDSA signature S
    
    // Public inputs
    signal input trustedIssuerHash;  // Hash of trusted issuer list
    signal input currentTimestamp;   // Current block timestamp
    signal input minVotingWeight;    // Minimum required voting weight
    
    // Outputs
    signal output vcCommitment;      // VC commitment (public)
    signal output isValid;           // 1 if valid, 0 otherwise
    
    // 1. Compute VC commitment
    component vcHash = Poseidon(5);
    vcHash.inputs[0] <== vcIssuer;
    vcHash.inputs[1] <== vcSubject;
    vcHash.inputs[2] <== vcClaim;
    vcHash.inputs[3] <== vcIssuanceDate;
    vcHash.inputs[4] <== vcExpirationDate;
    vcCommitment <== vcHash.out;
    
    // 2. Verify issuer is trusted
    component issuerCheck = Poseidon(1);
    issuerCheck.inputs[0] <== vcIssuer;
    component issuerValid = IsEqual();
    issuerValid.in[0] <== issuerCheck.out;
    issuerValid.in[1] <== trustedIssuerHash;
    
    // 3. Verify VC is not expired
    component notExpired = GreaterThan(64);
    notExpired.in[0] <== vcExpirationDate;
    notExpired.in[1] <== currentTimestamp;
    
    // 4. Verify VC has been issued
    component isIssued = GreaterThan(64);
    isIssued.in[0] <== currentTimestamp;
    isIssued.in[1] <== vcIssuanceDate;
    
    // 5. Verify voting weight meets minimum
    component weightCheck = GreaterEqThan(64);
    weightCheck.in[0] <== vcClaim;
    weightCheck.in[1] <== minVotingWeight;
    
    // 6. Verify EdDSA signature
    component sigVerify = EdDSAMiMCVerifier();
    sigVerify.enabled <== 1;
    sigVerify.Ax <== vcIssuer; // Issuer public key x
    sigVerify.Ay <== trustedIssuerHash; // Issuer public key y (simplified)
    sigVerify.R8x <== vcSignatureR8x;
    sigVerify.R8y <== vcSignatureR8y;
    sigVerify.S <== vcSignatureS;
    sigVerify.M <== vcCommitment;
    
    // 7. Combine all checks (must be quadratic)
    signal check1;
    signal check2;
    check1 <== issuerValid.out * notExpired.out;
    check2 <== isIssued.out * weightCheck.out;
    isValid <== check1 * check2;
    
    // Constrain isValid to be 1
    isValid === 1;
}

component main {public [trustedIssuerHash, currentTimestamp, minVotingWeight]} = VCVerification();
