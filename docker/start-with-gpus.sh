#!/bin/bash
# Start multi-node setup with GPU mapping

set -e

echo "=========================================="
echo "Starting Multi-Node Setup with GPU Mapping"
echo "=========================================="

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Check if we're in the bind mount location
if [[ ! "$PWD" =~ ^/mnt/workspace ]]; then
    echo "⚠️  Note: For Docker snap, you may need to run from /mnt/workspace"
    echo "Try: cd /mnt/workspace/rccl-tests/docker && ./start-with-gpus.sh"
fi

echo ""
echo "Step 1: Building and starting containers..."
docker compose -f docker-compose.gpu-mapping.yml down 2>/dev/null || true
docker compose -f docker-compose.gpu-mapping.yml up -d

echo ""
echo "Step 2: Waiting for containers..."
sleep 5

echo ""
echo "Step 3: Setting up SSH keys..."
./setup-ssh-keys.sh

echo ""
echo "Step 4: Verifying GPU access in each container..."
for node in rccl-node{0..3}; do
    echo ""
    echo "=== $node GPU Status ==="
    docker exec $node rocm-smi --showid 2>&1 | head -15 || echo "Could not query GPUs"
done

echo ""
echo "=========================================="
echo "Setup Complete!"
echo "=========================================="
echo ""
echo "To run RCCL tests with 8 GPUs (2 per node):"
echo "  docker exec rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 \"-b 8 -e 128M -f 2\""
echo ""
echo "To access master node:"
echo "  docker exec -it rccl-node0 /bin/bash"
echo ""
