#!/bin/bash

echo "Setting up Groth16 trusted setup..."

PTAU_FILE="powersOfTau28_hez_final_14.ptau"
BUILD_DIR="build"

mkdir -p $BUILD_DIR

# Download Powers of Tau if not exists
if [ ! -f "$BUILD_DIR/$PTAU_FILE" ]; then
    echo "Downloading Powers of Tau ceremony file..."
    wget -P $BUILD_DIR https://hermez.s3-eu-west-1.amazonaws.com/$PTAU_FILE
fi

# Generate proving and verification keys for each circuit
circuits=("vc_verification" "vote_generation" "vote_aggregation")

for circuit in "${circuits[@]}"; do
    echo "Generating keys for $circuit..."
    
    # Generate zkey
    snarkjs groth16 setup $BUILD_DIR/${circuit}.r1cs $BUILD_DIR/$PTAU_FILE $BUILD_DIR/${circuit}_0000.zkey
    
    # Contribute to ceremony (using random beacon for demo)
    snarkjs zkey contribute $BUILD_DIR/${circuit}_0000.zkey $BUILD_DIR/${circuit}_final.zkey --name="First contribution" -v -e="random entropy"
    
    # Export verification key
    snarkjs zkey export verificationkey $BUILD_DIR/${circuit}_final.zkey $BUILD_DIR/${circuit}_verification_key.json
    
    # Generate Solidity verifier
    snarkjs zkey export solidityverifier $BUILD_DIR/${circuit}_final.zkey ../contracts/src/${circuit^}Verifier.sol
    
    echo "Keys generated for $circuit"
done

echo "Trusted setup complete!"
echo "Verification keys and Solidity verifiers generated"
