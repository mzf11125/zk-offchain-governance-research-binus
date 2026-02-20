#!/bin/bash

echo "=================================="
echo "ZK Governance System - Quick Start"
echo "=================================="
echo ""

# Check prerequisites
echo "Checking prerequisites..."

# Check Node.js
if ! command -v node &> /dev/null; then
    echo "❌ Node.js not found. Please install Node.js 18+"
    exit 1
fi
echo "✅ Node.js $(node --version)"

# Check npm
if ! command -v npm &> /dev/null; then
    echo "❌ npm not found"
    exit 1
fi
echo "✅ npm $(npm --version)"

# Check Circom
if ! command -v circom &> /dev/null; then
    echo "⚠️  Circom not found. Install from: https://docs.circom.io/getting-started/installation/"
    echo "   Or run: curl -sSL https://github.com/iden3/circom/releases/download/v2.1.6/circom-linux-amd64 -o /usr/local/bin/circom && chmod +x /usr/local/bin/circom"
else
    echo "✅ Circom $(circom --version)"
fi

# Check Foundry
if ! command -v forge &> /dev/null; then
    echo "⚠️  Foundry not found. Install from: https://book.getfoundry.sh/getting-started/installation"
    echo "   Or run: curl -L https://foundry.paradigm.xyz | bash && foundryup"
else
    echo "✅ Foundry $(forge --version | head -n 1)"
fi

echo ""
echo "=================================="
echo "Installation Steps"
echo "=================================="
echo ""

# Step 1: Install npm dependencies
echo "Step 1: Installing npm dependencies..."
npm install
if [ $? -eq 0 ]; then
    echo "✅ Dependencies installed"
else
    echo "❌ Failed to install dependencies"
    exit 1
fi

echo ""
echo "=================================="
echo "Next Steps"
echo "=================================="
echo ""
echo "To complete setup, run these commands:"
echo ""
echo "1. Compile circuits (requires Circom):"
echo "   npm run compile:circuits"
echo ""
echo "2. Run trusted setup (downloads ~2GB Powers of Tau):"
echo "   npm run setup:trusted"
echo ""
echo "3. Compile smart contracts:"
echo "   npm run compile:contracts"
echo ""
echo "4. Run tests:"
echo "   npm run test:circuits"
echo "   npm run test:contracts"
echo ""
echo "5. Deploy to local testnet:"
echo "   # Terminal 1:"
echo "   anvil"
echo "   # Terminal 2:"
echo "   cd contracts && forge script script/Deploy.s.sol --rpc-url http://localhost:8545 --broadcast"
echo ""
echo "=================================="
echo "Documentation"
echo "=================================="
echo ""
echo "📖 Architecture: docs/ARCHITECTURE.md"
echo "📖 Setup Guide: docs/SETUP.md"
echo "📖 Implementation: IMPLEMENTATION.md"
echo ""
echo "For questions, open an issue on GitHub"
echo ""
