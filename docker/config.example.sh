#!/bin/bash
# Configuration file for multi-node RCCL testing
# Copy this to config.sh and customize as needed

# ============================================================================
# CONTAINER CONFIGURATION
# ============================================================================

# Number of containers/nodes to create
NUM_NODES=4

# Base image to use
BASE_IMAGE="docker.io/rocm/pytorch:rocm7.0.2_ubuntu22.04_py3.10_pytorch_release_2.7.1"

# Container names prefix
CONTAINER_PREFIX="rccl-node"

# Network configuration
NETWORK_NAME="rccl-network"
NETWORK_SUBNET="172.20.0.0/16"
NETWORK_GATEWAY="172.20.0.1"
BASE_IP="172.20.0.10"  # First container will be .10, second .11, etc.

# User configuration
USERNAME="rocm-user"
USER_UID=1000
USER_GID=1000

# ============================================================================
# RESOURCE LIMITS
# ============================================================================

# Shared memory size per container
SHM_SIZE="16gb"

# CPU and memory limits (optional, uncomment to enable)
# CPU_LIMIT="8"
# MEMORY_LIMIT="32G"

# ============================================================================
# GPU CONFIGURATION
# ============================================================================

# Number of GPUs per node (used in hostfile)
GPUS_PER_NODE=2

# GPU devices to expose (default: all)
GPU_DEVICES="/dev/kfd /dev/dri"

# ============================================================================
# MPI CONFIGURATION
# ============================================================================

# MPI transport layer
MPI_PML="ucx"
MPI_BTL="^openib"

# Total number of MPI ranks (usually NUM_NODES * GPUS_PER_NODE)
TOTAL_RANKS=$((NUM_NODES * GPUS_PER_NODE))

# ============================================================================
# RCCL CONFIGURATION
# ============================================================================

# RCCL debug level (INFO, WARN, VERSION, or empty)
NCCL_DEBUG="INFO"

# Network interface name in containers
NCCL_SOCKET_IFNAME="eth0"

# Disable InfiniBand (required for Docker)
NCCL_IB_DISABLE=1

# Performance tuning
HSA_NO_SCRATCH_RECLAIM=1
NCCL_IGNORE_CPU_AFFINITY=1

# ============================================================================
# TEST CONFIGURATION
# ============================================================================

# Default test to run
DEFAULT_TEST="all_reduce_perf"

# Default test parameters
DEFAULT_MIN_BYTES="8"
DEFAULT_MAX_BYTES="128M"
DEFAULT_STEP_FACTOR="2"
DEFAULT_NUM_ITERS="20"
DEFAULT_WARMUP_ITERS="5"

# GPUs per thread in tests (usually 1 for best performance)
GPUS_PER_THREAD=1

# ============================================================================
# PATHS
# ============================================================================

# Path to RCCL build (relative to workspace)
RCCL_BUILD_PATH="/workspace/rccl/build/release"

# Path to RCCL-tests build (relative to workspace)
RCCL_TESTS_BUILD_PATH="/workspace/rccl-tests/build"

# Path to hostfile (relative to workspace)
HOSTFILE_PATH="/workspace/rccl-tests/docker/hostfile"

# ============================================================================
# DOCKER COMPOSE OPTIONS
# ============================================================================

# Privileged mode (required for GPU access)
PRIVILEGED=true

# IPC mode (host recommended for best performance)
IPC_MODE="host"

# Capabilities to add
CAPABILITIES="SYS_PTRACE SYS_ADMIN"

# Security options
SECCOMP="unconfined"

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

# Function to generate MPI command
generate_mpi_command() {
    local test_name="${1:-$DEFAULT_TEST}"
    local num_ranks="${2:-$TOTAL_RANKS}"
    local test_args="${3:--b $DEFAULT_MIN_BYTES -e $DEFAULT_MAX_BYTES -f $DEFAULT_STEP_FACTOR}"
    
    echo "mpirun --allow-run-as-root \\
        -np ${num_ranks} \\
        --hostfile ${HOSTFILE_PATH} \\
        --mca pml ${MPI_PML} \\
        --mca btl ${MPI_BTL} \\
        -x PATH=\${PATH} \\
        -x LD_LIBRARY_PATH=\${LD_LIBRARY_PATH} \\
        -x NCCL_DEBUG=${NCCL_DEBUG} \\
        -x NCCL_SOCKET_IFNAME=${NCCL_SOCKET_IFNAME} \\
        -x NCCL_IB_DISABLE=${NCCL_IB_DISABLE} \\
        -x HSA_NO_SCRATCH_RECLAIM=${HSA_NO_SCRATCH_RECLAIM} \\
        -x NCCL_IGNORE_CPU_AFFINITY=${NCCL_IGNORE_CPU_AFFINITY} \\
        ${RCCL_TESTS_BUILD_PATH}/${test_name} ${test_args} -g ${GPUS_PER_THREAD}"
}

# Function to print configuration
print_config() {
    echo "Multi-Node RCCL Configuration:"
    echo "================================"
    echo "Nodes: ${NUM_NODES}"
    echo "GPUs per node: ${GPUS_PER_NODE}"
    echo "Total ranks: ${TOTAL_RANKS}"
    echo "Network: ${NETWORK_SUBNET}"
    echo "Base image: ${BASE_IMAGE}"
    echo "================================"
}

# ============================================================================
# ADVANCED OPTIONS
# ============================================================================

# Enable profiling (set to 1 to enable rocprof)
ENABLE_PROFILING=0

# Profiling options
ROCPROF_OPTS="--hip-trace --hsa-trace --stats --sys-trace"

# Enable debugging (set to 1 to enable gdb)
ENABLE_DEBUG=0

# Additional environment variables (space-separated)
EXTRA_ENV_VARS=""

# Additional MPI flags
EXTRA_MPI_FLAGS=""

# Additional docker-compose volumes
# Format: "host_path:container_path"
EXTRA_VOLUMES=""

