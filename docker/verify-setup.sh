#!/bin/bash
# Verification script for multi-node RCCL setup

echo "==============================================================================="
echo "Multi-Node RCCL Setup Verification"
echo "==============================================================================="
echo ""

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

ERRORS=0
WARNINGS=0

# Check required files
echo "Checking required files..."
REQUIRED_FILES=(
    "Dockerfile.multinode"
    "docker-compose.multinode.yml"
    "docker-entrypoint.sh"
    "hostfile"
    "setup-multinode.sh"
    "start-multinode.sh"
    "stop-multinode.sh"
    "setup-ssh-keys.sh"
    "run-multinode-tests.sh"
    "check-nodes.sh"
    "Makefile.multinode"
    "README-MULTINODE.md"
    "QUICKSTART-MULTINODE.md"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [ -f "$file" ]; then
        echo "  ✓ $file"
    else
        echo "  ✗ $file - MISSING!"
        ((ERRORS++))
    fi
done

echo ""
echo "Checking executable permissions..."
EXEC_FILES=(
    "docker-entrypoint.sh"
    "setup-multinode.sh"
    "start-multinode.sh"
    "stop-multinode.sh"
    "setup-ssh-keys.sh"
    "run-multinode-tests.sh"
    "check-nodes.sh"
)

for file in "${EXEC_FILES[@]}"; do
    if [ -x "$file" ]; then
        echo "  ✓ $file is executable"
    else
        echo "  ✗ $file is not executable"
        ((ERRORS++))
    fi
done

echo ""
echo "Checking Docker installation..."
if command -v docker &> /dev/null; then
    echo "  ✓ Docker is installed ($(docker --version))"
else
    echo "  ✗ Docker is NOT installed"
    ((ERRORS++))
fi

if command -v docker-compose &> /dev/null; then
    echo "  ✓ docker-compose is installed ($(docker-compose --version))"
else
    echo "  ✗ docker-compose is NOT installed"
    ((ERRORS++))
fi

echo ""
echo "Checking GPU devices..."
if [ -e /dev/kfd ] && [ -e /dev/dri ]; then
    echo "  ✓ GPU devices found (/dev/kfd, /dev/dri)"
else
    echo "  ⚠ GPU devices not found - ROCm may not be installed"
    ((WARNINGS++))
fi

echo ""
echo "Checking RCCL..."
if [ -d "../build" ]; then
    echo "  ✓ RCCL-tests build directory exists"
    if [ -f "../build/all_reduce_perf" ]; then
        echo "  ✓ RCCL-tests binaries found"
    else
        echo "  ⚠ RCCL-tests binaries not found - may need to build"
        ((WARNINGS++))
    fi
else
    echo "  ⚠ RCCL-tests build directory not found"
    ((WARNINGS++))
fi

if [ -d "../../rccl" ]; then
    echo "  ✓ RCCL directory exists"
    if [ -d "../../rccl/build" ]; then
        echo "  ✓ RCCL build directory exists"
    else
        echo "  ⚠ RCCL build directory not found - may need to build"
        ((WARNINGS++))
    fi
else
    echo "  ⚠ RCCL directory not found"
    ((WARNINGS++))
fi

echo ""
echo "Checking existing containers..."
if docker ps -a | grep -q rccl-node; then
    echo "  ⚠ Found existing rccl-node containers:"
    docker ps -a | grep rccl-node | awk "{print \"    - \"\$NF\" (\"\$7\")\"}"
    echo "  Run ./stop-multinode.sh to clean them up"
    ((WARNINGS++))
else
    echo "  ✓ No existing containers found"
fi

echo ""
echo "==============================================================================="
echo "Verification Summary"
echo "==============================================================================="
echo "Errors: $ERRORS"
echo "Warnings: $WARNINGS"
echo ""

if [ $ERRORS -eq 0 ]; then
    echo "✓ Setup verification PASSED!"
    echo ""
    echo "You are ready to start the multi-node environment."
    echo ""
    echo "Quick start:"
    echo "  make -f Makefile.multinode setup"
    echo ""
    echo "Or see QUICKSTART-MULTINODE.md for detailed instructions."
    exit 0
else
    echo "✗ Setup verification FAILED!"
    echo ""
    echo "Please fix the errors above before proceeding."
    exit 1
fi
