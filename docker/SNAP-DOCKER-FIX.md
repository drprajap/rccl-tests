# Docker Snap Permission Fix

## Problem
Docker installed via snap cannot access `/dev/data/` due to snap confinement restrictions.

## Solution
A bind mount has been created to make the workspace accessible to Docker snap:

```bash
sudo mount --bind /dev/data/diprajap/workspace /mnt/workspace
```

## Usage

### Option 1: Work from /mnt/workspace (Recommended)
```bash
cd /mnt/workspace/rccl-tests/docker
./start-multinode.sh
```

### Option 2: Use the original location (requires sudo)
```bash
cd /dev/data/diprajap/workspace/rccl-tests/docker
sudo docker compose -f docker-compose.multinode.yml up -d
```

## Make Bind Mount Permanent (Optional)
Add to `/etc/fstab`:
```
/dev/data/diprajap/workspace /mnt/workspace none bind 0 0
```

## Quick Commands from /mnt/workspace

```bash
# Setup
cd /mnt/workspace/rccl-tests/docker
make -f Makefile.multinode setup

# Run test
make -f Makefile.multinode test

# Check status
make -f Makefile.multinode check

# Stop
make -f Makefile.multinode stop
```

## Current Status
✓ Bind mount created at /mnt/workspace
✓ Docker snap can access files  
✓ Ready to run multi-node tests

## Remove Bind Mount (if needed)
```bash
sudo umount /mnt/workspace
```
