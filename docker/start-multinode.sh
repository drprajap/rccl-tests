#!/bin/bash
# Script to start multi-node RCCL testing environment

set -e

echo "=========================================="
echo "Starting Multi-Node RCCL Testing Setup"
echo "=========================================="

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if docker compose is installed
if ! command -v docker compose &> /dev/null; then
    echo "Error: docker compose is not installed"
    echo "Please install docker compose first"
    exit 1
fi

# Build and start the containers
echo "Building Docker image..."
docker compose -f "$SCRIPT_DIR/docker-compose.multinode.yml" build

echo "Starting containers..."
docker compose -f "$SCRIPT_DIR/docker-compose.multinode.yml" up -d

echo "Waiting for containers to be ready..."
sleep 5

# Verify containers are running
echo "Checking container status..."
docker compose -f "$SCRIPT_DIR/docker-compose.multinode.yml" ps

echo "=========================================="
echo "Multi-node setup is ready!"
echo "=========================================="
echo ""
echo "Available nodes:"
echo "  - rccl-node0 (172.20.0.10)"
echo "  - rccl-node1 (172.20.0.11)"
echo "  - rccl-node2 (172.20.0.12)"
echo "  - rccl-node3 (172.20.0.13)"
echo ""
echo "To access the master node:"
echo "  docker exec -it rccl-node0 /bin/bash"
echo ""
echo "To run multi-node tests from the master node:"
echo "  docker exec -it rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh"
echo ""
