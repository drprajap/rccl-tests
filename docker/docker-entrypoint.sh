#!/bin/bash
# Docker entrypoint script for multi-node RCCL testing

# Start SSH service
sudo service ssh start

# Fix ROCm library version mismatch (ROCm 6.x tests on ROCm 7.x container)
if [ ! -e /opt/rocm/lib/libamdhip64.so.6 ] && [ -e /opt/rocm/lib/libamdhip64.so.7 ]; then
    sudo ln -sf /opt/rocm/lib/libamdhip64.so.7 /opt/rocm/lib/libamdhip64.so.6
fi

# Set up ROCm environment
export PATH=/opt/rocm/bin:${PATH}
export LD_LIBRARY_PATH=/opt/rocm/lib:${LD_LIBRARY_PATH}

# If RCCL and RCCL-tests are mounted, set up environment
if [ -d "/workspace/rccl" ]; then
    export RCCL_HOME=/workspace/rccl
    export LD_LIBRARY_PATH=/workspace/rccl/build/release:${LD_LIBRARY_PATH}
fi

if [ -d "/workspace/rccl-tests" ]; then
    export RCCL_TESTS_HOME=/workspace/rccl-tests
fi

# Set MPI environment variables for better performance
export OMPI_MCA_btl_vader_single_copy_mechanism=none
export OMPI_MCA_pml=ucx
export OMPI_MCA_btl=^openib

# Set RCCL environment variables
export NCCL_DEBUG=INFO
export NCCL_SOCKET_IFNAME=eth0
export NCCL_IB_DISABLE=1
export HSA_NO_SCRATCH_RECLAIM=1
export NCCL_IGNORE_CPU_AFFINITY=1

# Execute the command
exec "$@"
