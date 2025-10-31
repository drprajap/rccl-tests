# GPU Mapping Guide for Multi-Node Docker Setup

## The Problem

By default, all Docker containers share the same GPU(s), which prevents running true multi-node multi-GPU tests.

## Solutions

### Solution 1: GPU Device Mapping (Recommended if you have 4+ GPUs)

If your host has multiple GPUs, assign specific GPUs to each container.

#### Prerequisites
- Host with multiple AMD GPUs (4+ for 4-node setup)
- Each GPU accessible via `/dev/dri/cardN` and `/dev/dri/renderDN`

#### Check Your GPUs
```bash
# List all available GPUs
rocm-smi --showid

# List DRI devices
ls -la /dev/dri/
```

#### Configuration

**File**: `docker-compose.gpu-mapping.yml`

This file assigns:
- Node 0: GPUs 0-1 (card0, card1)
- Node 1: GPUs 2-3 (card2, card3)
- Node 2: GPUs 4-5 (card4, card5)
- Node 3: GPUs 6-7 (card6, card7)

#### Usage

```bash
# Use the GPU-mapped compose file
cd /mnt/workspace/rccl-tests/docker
docker compose -f docker-compose.gpu-mapping.yml up -d

# Setup SSH
./setup-ssh-keys.sh

# Run tests with 8 GPUs (2 per node)
docker exec rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

#### Customization for Different GPU Counts

**For 4 GPUs (1 per node)**:
```yaml
rccl-node0:
  devices:
    - /dev/kfd
    - /dev/dri/card0
    - /dev/dri/renderD128
  environment:
    - ROCR_VISIBLE_DEVICES=0
```

**For 2 GPUs (split between 2 nodes)**:
```yaml
# Only use rccl-node0 and rccl-node1
# Node 0: GPU 0
# Node 1: GPU 1
```

---

### Solution 2: Use Docker Runtime GPU Selection

Use `--gpus` flag with Docker:

```bash
# Start individual containers with specific GPUs
docker run --gpus '"device=0,1"' rccl-multinode:latest  # Node 0
docker run --gpus '"device=2,3"' rccl-multinode:latest  # Node 1
```

---

### Solution 3: Single-Node Multi-GPU (Simplest)

If you just need to test RCCL with multiple GPUs, run directly on the host:

```bash
cd /dev/data/diprajap/workspace/rccl-tests/build

# 8 GPUs, 1 process per GPU
mpirun -np 8 --bind-to numa \
  ./all_reduce_perf -b 8 -e 128M -f 2 -g 1

# 4 GPUs
mpirun -np 4 --bind-to numa \
  ./all_reduce_perf -b 8 -e 128M -f 2 -g 1
```

**Pros**: 
- No Docker overhead
- Direct GPU access
- Full performance

**Cons**: 
- Single node only (no multi-node testing)
- No network emulation

---

### Solution 4: Real Multi-Node Cluster (Production)

For true multi-node testing with separate physical machines:

#### Setup
1. Deploy containers on multiple physical hosts
2. Each host has its own GPU(s)
3. Connect via real network fabric

#### Example Deployment

**On Node 1 (host1)**:
```bash
docker run --gpus all --network host \
  --name rccl-node0 -h rccl-node0 \
  rccl-multinode:latest
```

**On Node 2 (host2)**:
```bash
docker run --gpus all --network host \
  --name rccl-node1 -h rccl-node1 \
  rccl-multinode:latest
```

**Configure MPI hostfile**:
```
host1 slots=8
host2 slots=8
```

---

### Solution 5: Kubernetes with GPU Scheduling

For large-scale deployments:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: rccl-node0
spec:
  containers:
  - name: rccl
    image: rccl-multinode:latest
    resources:
      limits:
        amd.com/gpu: 2  # Request 2 GPUs
```

---

## Troubleshooting GPU Visibility

### Check GPU Visibility in Container

```bash
# Enter container
docker exec -it rccl-node0 /bin/bash

# Check visible GPUs
rocm-smi

# Check ROCm devices
ls -la /dev/kfd /dev/dri/

# Test GPU access
rocminfo | grep "Name:" | head -5
```

### Common Issues

#### Issue: "No ROCm-capable device detected"
**Cause**: Container can't access GPU devices
**Fix**: 
- Verify GPU devices are mapped in docker-compose
- Check container has `--privileged` or correct capabilities
- Verify user is in `video` group

#### Issue: All containers see all GPUs
**Cause**: GPU device mapping not configured
**Fix**: Use `docker-compose.gpu-mapping.yml` or set `ROCR_VISIBLE_DEVICES`

#### Issue: GPU enumeration wrong
**Cause**: Card numbers don't match render node numbers
**Fix**: 
```bash
# Find correct mapping
for i in /dev/dri/card*; do
  echo "$i -> $(udevadm info $i | grep DRM_NAME)"
done
```

---

## Performance Considerations

### GPU Isolation
- **With Mapping**: Each container sees only assigned GPUs (isolated)
- **Without Mapping**: All containers share all GPUs (conflicts)

### Network Performance
- **Docker Bridge**: ~10-20 Gbps (Docker network overhead)
- **Host Network**: Near-native speed (use `network_mode: host`)
- **Real Cluster**: Depends on interconnect (IB, RoCE, etc.)

### Recommendations
1. Use GPU mapping if you have multiple GPUs
2. Use `ipc: host` for better shared memory performance
3. Use `network_mode: host` for better network performance
4. Assign 1-2 GPUs per container (matches typical node configuration)

---

## Quick Start with GPU Mapping

```bash
# 1. Check your GPUs
rocm-smi --showid

# 2. Edit docker-compose.gpu-mapping.yml
#    - Adjust GPU assignments based on your hardware
#    - Update card numbers and render nodes

# 3. Start with GPU mapping
cd /mnt/workspace/rccl-tests/docker
docker compose -f docker-compose.gpu-mapping.yml up -d

# 4. Setup SSH
./setup-ssh-keys.sh

# 5. Verify GPUs in each container
for node in rccl-node{0..3}; do
  echo "=== $node ==="
  docker exec $node rocm-smi --showid
done

# 6. Run RCCL tests
docker exec rccl-node0 /workspace/rccl-tests/docker/run-multinode-tests.sh all_reduce_perf 8 "-b 8 -e 128M -f 2"
```

---

## Summary

| Solution | Complexity | Use Case | GPU Isolation | Multi-Node |
|----------|------------|----------|---------------|------------|
| GPU Mapping | Medium | 4+ GPUs on single host | ✅ Yes | ✅ Emulated |
| Single-Node | Low | Quick testing | ❌ No | ❌ No |
| Real Cluster | High | Production | ✅ Yes | ✅ Yes |
| Kubernetes | Very High | Large scale | ✅ Yes | ✅ Yes |

**Recommended**: 
- **Have 4+ GPUs?** → Use GPU Mapping
- **Need quick test?** → Single-Node Multi-GPU on host
- **Production?** → Real Multi-Node Cluster

---

*Last Updated: 2025-10-30*

