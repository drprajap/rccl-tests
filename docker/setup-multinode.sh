#!/bin/bash
# Master script to setup the entire multi-node environment

set -e

echo "========================================================================"
echo "Multi-Node RCCL Testing Environment - Complete Setup"
echo "========================================================================"

# Step 1: Start containers
echo ""
echo "Step 1/3: Starting containers..."
echo "----------------------------------------"
./start-multinode.sh

# Step 2: Setup SSH keys
echo ""
echo "Step 2/3: Setting up SSH keys..."
echo "----------------------------------------"
sleep 3  # Give containers time to fully start
./setup-ssh-keys.sh

# Step 3: Check status
echo ""
echo "Step 3/3: Verifying setup..."
echo "----------------------------------------"
./check-nodes.sh

echo ""
echo "========================================================================"
echo "Setup Complete!"
echo "========================================================================"
echo ""
echo "Your multi-node RCCL testing environment is ready."
echo ""
echo "To run tests:"
echo "  docker exec -it rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh"
echo ""
echo "To access the master node:"
echo "  docker exec -it rccl-node0 /bin/bash"
echo ""
echo "To check node status anytime:"
echo "  ./check-nodes.sh"
echo ""
echo "To stop the environment:"
echo "  ./stop-multinode.sh"
echo ""
