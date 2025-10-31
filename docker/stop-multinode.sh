#!/bin/bash
# Script to stop multi-node RCCL testing environment

set -e

echo "=========================================="
echo "Stopping Multi-Node RCCL Testing Setup"
echo "=========================================="

# Stop and remove the containers

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
docker compose -f "$SCRIPT_DIR/docker-compose.multinode.yml" down

echo "=========================================="
echo "Containers stopped and removed!"
echo "=========================================="
