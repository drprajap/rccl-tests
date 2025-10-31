#!/bin/bash
# Script to check the status of all nodes

set -e

NODES=("rccl-node0" "rccl-node1" "rccl-node2" "rccl-node3")

echo "=========================================="
echo "Checking Multi-Node Status"
echo "=========================================="

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Check if containers are running
echo ""
echo "Container Status:"
echo "----------------------------------------"
docker compose -f "$SCRIPT_DIR/docker-compose.multinode.yml" ps

echo ""
echo "GPU Status on Each Node:"
echo "----------------------------------------"
for node in "${NODES[@]}"; do
    echo ""
    echo "[${node}]:"
    if docker exec ${node} which rocm-smi &> /dev/null; then
        docker exec ${node} rocm-smi --showid 2>&1 | head -n 10 || echo "  No GPUs detected or rocm-smi failed"
    else
        echo "  rocm-smi not found"
    fi
done

echo ""
echo "Network Connectivity:"
echo "----------------------------------------"
for node in "${NODES[@]}"; do
    echo "Ping ${node}: $(docker exec rccl-node0 ping -c 1 -W 1 ${node} &> /dev/null && echo OK || echo FAILED)"
done

echo ""
echo "SSH Connectivity:"
echo "----------------------------------------"
for node in "${NODES[@]}"; do
    echo "SSH to ${node}: $(docker exec rccl-node0 ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no rocm-user@${node} echo OK 2>/dev/null || echo FAILED)"
done

echo ""
echo "MPI Test:"
echo "----------------------------------------"
if docker exec rccl-node0 which mpirun &> /dev/null; then
    echo "Running hostname across all nodes..."
    docker exec rccl-node0 mpirun --allow-run-as-root -np 4 --hostfile /workspace/rccl-tests/docker/hostfile hostname 2>&1 || echo "MPI test failed"
else
    echo "mpirun not found"
fi

echo ""
echo "=========================================="
