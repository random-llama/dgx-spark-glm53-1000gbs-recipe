#!/usr/bin/env bash
set -euo pipefail
WORKER="${WORKER:?Set WORKER=user@<worker-roce-ip>}"
PORT="${PORT:-8898}"
MIN_DISK_GIB="${MIN_DISK_GIB:-220}"

echo "=== Preflight 2x NVIDIA DGX Spark (Head + ${WORKER}) ==="
for node in local "$WORKER"; do
  echo "--- Checking ${node} ---"
  cmd='
    echo "arch=$(uname -m) kernel=$(uname -r)"
    nvidia-smi --query-gpu=name,driver_version --format=csv,noheader
    free -h | awk "/^Mem:/{print \"mem_avail=\" \$7}"
    df -BG / | awk "NR==2{print \"disk_free_gib=\" \$4}"
    docker info --format "docker={{.ServerVersion}}"
    ibv_devinfo -l 2>/dev/null | tr "\n" " "; echo ""
  '
  if [ "$node" = "local" ]; then
    bash -lc "$cmd"
  else
    ssh -o BatchMode=yes "$node" "$cmd"
  fi
done
echo "Preflight complete. Ensure at least ${MIN_DISK_GIB} GiB free NVMe on both nodes and port :${PORT} free."
