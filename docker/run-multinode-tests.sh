#!/bin/bash
# Script to run multi-node RCCL tests
# Usage: ./run-multinode-tests.sh [test_name] [num_gpus] [additional_args]

set -e

# Default values
TEST_NAME=${1:-all_reduce_perf}
NUM_GPUS=${2:-8}
ADDITIONAL_ARGS=${3:-"-b 8 -e 128M -f 2"}

# Paths
RCCL_TESTS_PATH=/workspace/rccl-tests/build
HOSTFILE=/workspace/rccl-tests/docker/hostfile

# Check if RCCL tests are built
if [ ! -f "${RCCL_TESTS_PATH}/${TEST_NAME}" ]; then
    echo "Error: ${TEST_NAME} not found in ${RCCL_TESTS_PATH}"
    echo "Please build RCCL tests first."
    exit 1
fi

# Check if hostfile exists
if [ ! -f "${HOSTFILE}" ]; then
    echo "Error: Hostfile not found at ${HOSTFILE}"
    exit 1
fi

echo "=========================================="
echo "Running RCCL Multi-Node Test"
echo "=========================================="
echo "Test: ${TEST_NAME}"
echo "Total GPUs: ${NUM_GPUS}"
echo "Additional Args: ${ADDITIONAL_ARGS}"
echo "=========================================="

# Run the test using mpirun
mpirun --allow-run-as-root \
    -np ${NUM_GPUS} \
    --hostfile ${HOSTFILE} \
    --mca pml ob1 \
    --mca btl tcp,self \
    --mca btl_tcp_if_include eth0 \
    --mca plm_rsh_args "-o StrictHostKeyChecking=no" \
    -x PATH=/opt/rocm/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    -x LD_LIBRARY_PATH=/opt/rocm/lib:/workspace/rccl/build/release \
    -x NCCL_DEBUG=INFO \
    -x NCCL_SOCKET_IFNAME=eth0 \
    -x NCCL_IB_DISABLE=1 \
    -x HSA_NO_SCRATCH_RECLAIM=1 \
    -x NCCL_IGNORE_CPU_AFFINITY=1 \
    ${RCCL_TESTS_PATH}/${TEST_NAME} ${ADDITIONAL_ARGS} -g 1

echo "=========================================="
echo "Test completed successfully!"
echo "=========================================="
