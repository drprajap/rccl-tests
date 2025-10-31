# Quick Start Guide: Multi-Node RCCL Testing

This guide will get you up and running with multi-node RCCL testing in under 5 minutes.

## Prerequisites Check

Ensure you have:
- Docker and docker-compose installed
- AMD GPU(s) with ROCm drivers
- RCCL built in `../rccl/build/release/`
- RCCL-tests built in `../build/`

## One-Command Setup

From the rccl-tests root directory:

```bash
cd docker
make -f Makefile.multinode setup
```

This will:
1. Build the Docker images
2. Start all 4 containers
3. Configure SSH between nodes
4. Verify everything is working

## Run Your First Test

```bash
make -f Makefile.multinode test
```

This runs a sample all_reduce test across 4 GPUs (1 per node).

## Accessing the Environment

### Open a shell in the master node:
```bash
make -f Makefile.multinode shell
```

### Or use docker directly:
```bash
docker exec -it rccl-node0 /bin/bash
```

## Running Tests

### Method 1: Using the helper script (recommended)

```bash
# From host
docker exec -it rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"

# From inside the container
/workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

### Method 2: Using MPI directly

```bash
# Inside the master node (rccl-node0)
mpirun --allow-run-as-root \
    -np 8 \
    --hostfile /workspace/rccl-tests/docker/hostfile \
    --mca pml ucx --mca btl ^openib \
    -x NCCL_DEBUG=INFO \
    -x NCCL_SOCKET_IFNAME=eth0 \
    -x NCCL_IB_DISABLE=1 \
    /workspace/rccl-tests/build/all_reduce_perf -b 8 -e 128M -f 2 -g 1
```

## Test Examples

### All-Reduce (most common)
```bash
./run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

### All-Gather
```bash
./run-multinode-tests.sh all_gather_perf 8 "-b 8 -e 128M -f 2"
```

### Broadcast
```bash
./run-multinode-tests.sh broadcast_perf 8 "-b 8 -e 128M -f 2"
```

### Reduce-Scatter
```bash
./run-multinode-tests.sh reduce_scatter_perf 8 "-b 8 -e 128M -f 2"
```

## Checking Status

```bash
make -f Makefile.multinode check
```

This shows:
- Container status
- GPU detection on each node
- Network connectivity
- SSH connectivity
- MPI functionality

## Stopping the Environment

```bash
make -f Makefile.multinode stop
```

## Cleaning Up

To remove containers and volumes:

```bash
make -f Makefile.multinode clean
```

## Common Issues

### GPUs Not Detected
```bash
# Verify GPU access from host
ls -la /dev/kfd /dev/dri

# Check inside container
docker exec -it rccl-node0 rocm-smi
```

### SSH Connection Failed
```bash
# Re-run SSH setup
make -f Makefile.multinode ssh-setup
```

### MPI Errors
```bash
# Check node status
make -f Makefile.multinode check

# View logs
make -f Makefile.multinode logs
```

## Available Make Commands

```bash
make -f Makefile.multinode help
```

Shows all available commands:
- `setup` - Complete setup
- `start` - Start containers
- `stop` - Stop containers
- `check` - Check status
- `ssh-setup` - Configure SSH
- `test` - Run sample test
- `shell` - Open shell
- `clean` - Clean up everything
- `logs` - View logs

## Node Configuration

| Node | Hostname | IP Address | Slots |
|------|----------|------------|-------|
| 0 | rccl-node0 | 172.20.0.10 | 2 |
| 1 | rccl-node1 | 172.20.0.11 | 2 |
| 2 | rccl-node2 | 172.20.0.12 | 2 |
| 3 | rccl-node3 | 172.20.0.13 | 2 |

Total: 8 slots (adjust based on actual GPUs per node)

## Next Steps

- Read `README-MULTINODE.md` for detailed documentation
- Modify `hostfile` to adjust GPU counts per node
- Edit `docker-compose.multinode.yml` to add/remove nodes
- Check RCCL environment variables for tuning

## Getting Help

1. Check the detailed README: `README-MULTINODE.md`
2. View container logs: `make -f Makefile.multinode logs`
3. Check node status: `make -f Makefile.multinode check`
4. RCCL docs: https://github.com/ROCm/rccl
5. RCCL-Tests docs: https://github.com/ROCm/rccl-tests

## Performance Tips

1. Use 1 MPI rank per GPU (`-g 1`)
2. Set appropriate message sizes with `-b` and `-e`
3. Use step factor `-f 2` for power-of-2 sizes
4. Run multiple iterations with `-n 20` or more
5. Check `NCCL_DEBUG=INFO` output for communication patterns

---

**Ready to test?** Just run: `make -f Makefile.multinode setup && make -f Makefile.multinode test`
