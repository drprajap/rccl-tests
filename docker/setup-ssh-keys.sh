#!/bin/bash
# Script to setup SSH keys across all nodes for passwordless SSH

set -e

NODES=("rccl-node0" "rccl-node1" "rccl-node2" "rccl-node3")

echo "=========================================="
echo "Setting up SSH keys across all nodes"
echo "=========================================="

# Get the master nodes SSH public key
echo "Retrieving SSH public key from master node..."
MASTER_KEY=$(docker exec rccl-node0 cat /home/rocm-user/.ssh/id_rsa.pub)

# Distribute the key to all nodes
for node in "${NODES[@]}"; do
    echo "Configuring ${node}..."
    docker exec ${node} bash -c "echo \"${MASTER_KEY}\" >> /home/rocm-user/.ssh/authorized_keys"
    docker exec ${node} bash -c "chmod 600 /home/rocm-user/.ssh/authorized_keys"
done

echo "=========================================="
echo "Testing SSH connectivity..."
echo "=========================================="

# Test SSH from master to all nodes
for node in "${NODES[@]}"; do
    echo "Testing SSH to ${node}..."
    docker exec rccl-node0 ssh -o StrictHostKeyChecking=no rocm-user@${node} "echo \"SSH to ${node} successful\""
done

echo "=========================================="
echo "SSH setup completed successfully!"
echo "=========================================="
