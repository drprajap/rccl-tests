# Multi-Node RCCL Testing with Docker

This directory contains Docker-based setup for emulating a multi-node environment to run RCCL multi-node tests. The setup uses Docker containers to simulate multiple nodes connected via a network, with SSH and MPI configured for inter-node communication.

## Overview

The multi-node setup consists of:
- **4 Docker containers** (rccl-node0, rccl-node1, rccl-node2, rccl-node3)
- Each node runs ROCm 7.0.2 with PyTorch
- Nodes are connected via a Docker bridge network (172.20.0.0/16)
- SSH is configured for passwordless authentication between nodes
- OpenMPI is installed and configured for multi-node communication
- RCCL and RCCL-tests are mounted from the host system

## Prerequisites

- Docker and docker-compose installed
- AMD GPU(s) with ROCm support
- RCCL library built (in ../rccl directory)
- RCCL-tests built (in the parent directory)
- Sufficient GPU memory and system resources

## Directory Structure

```
docker/
├── Dockerfile.multinode          # Multi-node Docker image definition
├── docker-compose.multinode.yml  # Container orchestration
├── docker-entrypoint.sh          # Container startup script
├── hostfile                       # MPI hostfile for node discovery
├── start-multinode.sh            # Script to start all containers
├── stop-multinode.sh             # Script to stop all containers
├── setup-ssh-keys.sh             # Script to configure SSH keys
├── run-multinode-tests.sh        # Script to run RCCL tests
└── README-MULTINODE.md           # This file
```

## Quick Start

### 1. Build RCCL and RCCL-tests

Before starting the multi-node setup, ensure RCCL and RCCL-tests are built:

```bash
# Build RCCL
cd ../rccl
mkdir -p build && cd build
cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/opt/rocm ..
make -j\$(nproc)

# Build RCCL-tests
cd ../../rccl-tests
mkdir -p build && cd build
cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH=/opt/rocm -DUSE_MPI=ON ..
make -j\$(nproc)
```

### 2. Start the Multi-Node Environment

From the rccl-tests directory:

```bash
cd docker
./start-multinode.sh
```

This will:
- Build the Docker image (first time only)
- Start 4 containers (rccl-node0, rccl-node1, rccl-node2, rccl-node3)
- Configure networking between nodes

### 3. Setup SSH Keys (First Time Only)

After starting the containers for the first time, setup SSH keys:

```bash
./setup-ssh-keys.sh
```

This enables passwordless SSH between all nodes, required for MPI.

### 4. Run Multi-Node Tests

Enter the master node and run tests:

```bash
# Access the master node
docker exec -it rccl-node0 /bin/bash

# Inside the container, run tests
/workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

Or run directly from the host:

```bash
docker exec -it rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

### 5. Stop the Environment

```bash
./stop-multinode.sh
```

## Detailed Usage

### Container Configuration

Each container is configured with:
- **Hostname**: rccl-node0, rccl-node1, rccl-node2, rccl-node3
- **IP Address**: 172.20.0.10, 172.20.0.11, 172.20.0.12, 172.20.0.13
- **Shared Memory**: 16GB
- **GPU Access**: /dev/kfd and /dev/dri
- **User**: rocm-user (UID 1000)

### Modifying the Number of Nodes

To change the number of nodes, edit `docker-compose.multinode.yml`:

1. Add/remove service definitions
2. Update the hostfile with the new node entries
3. Adjust IP addresses in the 172.20.0.0/16 subnet

### Running Different Tests

The `run-multinode-tests.sh` script accepts three parameters:

```bash
./run-multinode-tests.sh <test_name> <num_gpus> <additional_args>
```

Examples:

```bash
# All-reduce test with 8 GPUs
./run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"

# All-gather test with 4 GPUs
./run-multinode-tests.sh all_gather_perf 4 "-b 1K -e 1G -f 2"

# Broadcast test with 16 GPUs
./run-multinode-tests.sh broadcast_perf 16 "-b 8 -e 256M -f 2"

# Reduce-scatter test with custom parameters
./run-multinode-tests.sh reduce_scatter_perf 8 "-b 8 -e 128M -f 2 -c 10"
```

### Available RCCL Tests

- `all_reduce_perf` - All-Reduce performance test
- `all_gather_perf` - All-Gather performance test
- `broadcast_perf` - Broadcast performance test
- `reduce_perf` - Reduce performance test
- `reduce_scatter_perf` - Reduce-Scatter performance test
- `alltoall_perf` - All-to-All performance test
- `sendrecv_perf` - Send-Receive performance test
- `scatter_perf` - Scatter performance test
- `gather_perf` - Gather performance test

### Manual MPI Commands

You can also run MPI commands manually from inside the master node:

```bash
# Enter the master node
docker exec -it rccl-node0 /bin/bash

# Run a simple MPI test
mpirun --allow-run-as-root -np 8 --hostfile /workspace/rccl-tests/docker/hostfile hostname

# Run RCCL test manually
mpirun --allow-run-as-root \
    -np 8 \
    --hostfile /workspace/rccl-tests/docker/hostfile \
    --mca pml ucx \
    --mca btl ^openib \
    -x NCCL_DEBUG=INFO \
    -x NCCL_SOCKET_IFNAME=eth0 \
    -x NCCL_IB_DISABLE=1 \
    /workspace/rccl-tests/build/all_reduce_perf -b 8 -e 128M -f 2 -g 1
```

## Environment Variables

Key environment variables for RCCL multi-node testing:

- `NCCL_DEBUG`: Set to INFO, WARN, or VERSION for debugging
- `NCCL_SOCKET_IFNAME`: Network interface to use (eth0 for Docker)
- `NCCL_IB_DISABLE`: Set to 1 to disable InfiniBand (required for Docker)
- `HSA_NO_SCRATCH_RECLAIM`: Set to 1 for better MI300 performance
- `NCCL_IGNORE_CPU_AFFINITY`: Set to 1 to ignore CPU affinity warnings

## Troubleshooting

### Container Fails to Start

```bash
# Check Docker logs
docker logs rccl-node0

# Verify GPU access
docker exec -it rccl-node0 rocm-smi

# Check if SSH service is running
docker exec -it rccl-node0 sudo service ssh status
```

### SSH Connection Issues

```bash
# Re-run SSH setup
./setup-ssh-keys.sh

# Test SSH manually
docker exec -it rccl-node0 ssh rccl-node1 hostname
```

### MPI Fails to Launch

```bash
# Check MPI installation
docker exec -it rccl-node0 which mpirun

# Test MPI connectivity
docker exec -it rccl-node0 mpirun --allow-run-as-root -np 4 --hostfile /workspace/rccl-tests/docker/hostfile hostname

# Check network connectivity
docker exec -it rccl-node0 ping -c 3 rccl-node1
```

### GPU Not Detected

```bash
# Verify GPU devices are accessible
ls -la /dev/kfd /dev/dri

# Check ROCm installation
docker exec -it rccl-node0 rocminfo

# Verify container has GPU access
docker exec -it rccl-node0 rocm-smi
```

## Performance Considerations

1. **GPU Distribution**: For best results, use one MPI rank per GPU (`-g 1`)
2. **Message Sizes**: Test different message sizes with `-b` and `-e` flags
3. **Warm-up Iterations**: Use `-w` to set warm-up iterations
4. **Number of Iterations**: Use `-n` to set the number of test iterations
5. **Network Interface**: Ensure `NCCL_SOCKET_IFNAME=eth0` is set correctly

## Limitations

1. **Single Host**: All containers run on a single physical host
2. **Shared GPU**: Containers share the same GPU(s) on the host
3. **Network Emulation**: Uses Docker networking, not real network fabric
4. **No InfiniBand**: Docker setup cannot test InfiniBand/RDMA features
5. **Performance**: May not reflect true multi-node performance

## Advanced Configuration

### Custom Network Configuration

Edit `docker-compose.multinode.yml` to change network settings:

```yaml
networks:
  rccl-network:
    driver: bridge
    ipam:
      config:
        - subnet: 172.20.0.0/16
          gateway: 172.20.0.1
```

### Resource Limits

Add resource limits to containers:

```yaml
services:
  rccl-node0:
    # ... existing config ...
    deploy:
      resources:
        limits:
          cpus: "8"
          memory: 32G
```

### Additional Volumes

Mount additional directories:

```yaml
volumes:
  - ../:/workspace/rccl-tests
  - ../../rccl:/workspace/rccl
  - /path/to/data:/data
```

## Contributing

When modifying the multi-node setup:

1. Test changes with a simple MPI command first
2. Verify SSH connectivity between all nodes
3. Run a basic RCCL test before complex tests
4. Document any new environment variables or configurations

## References

- [RCCL Documentation](https://github.com/ROCm/rccl)
- [RCCL-Tests Documentation](https://github.com/ROCm/rccl-tests)
- [ROCm Documentation](https://rocm.docs.amd.com/)
- [OpenMPI Documentation](https://www.open-mpi.org/doc/)

## License

This configuration follows the same license as RCCL-Tests.
