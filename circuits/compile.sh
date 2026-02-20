#!/bin/bash

echo "Compiling Circom circuits..."

# Compile VC verification circuit
echo "Compiling vc_verification.circom..."
circom vc_verification.circom --r1cs --wasm --sym -o build/

# Compile vote generation circuit
echo "Compiling vote_generation.circom..."
circom vote_generation.circom --r1cs --wasm --sym -o build/

# Compile vote aggregation circuit
echo "Compiling vote_aggregation.circom..."
circom vote_aggregation.circom --r1cs --wasm --sym -o build/

echo "Circuit compilation complete!"
echo "R1CS files, WASM, and symbols generated in build/"
