#!/bin/bash
# Quick fix for library version mismatch

echo "Creating library symlinks on all nodes..."
for node in rccl-node{0..3}; do
    if docker ps -q -f name=$node 2>/dev/null | grep -q .; then
        docker exec $node bash -c 'sudo ln -sf /opt/rocm/lib/libamdhip64.so.7 /opt/rocm/lib/libamdhip64.so.6 2>/dev/null' && echo "✓ Fixed $node"
    else
        echo "⚠ $node not running"
    fi
done

echo ""
echo "Verifying fix..."
docker exec rccl-node0 ldd /workspace/rccl-tests/build/all_reduce_perf 2>&1 | grep libamdhip64 | head -2

echo ""
echo "✅ Library fix applied! You can now run tests."
