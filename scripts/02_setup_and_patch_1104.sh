#!/usr/bin/env bash
set -euo pipefail
WORKER="${WORKER:?Set WORKER=user@<worker-roce-ip>}"
PORT="${PORT:-8898}"
NCCL_PORT="${NCCL_PORT:-29583}"
WORKDIR="${WORKDIR:-$HOME/glm53-lab}"
DATA_DIR="${DATA_DIR:-$WORKDIR/data}"
UPSTREAM_COMMIT="6c55c20"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_SRC="${SCRIPT_DIR}/../patches/0017-glm-cuda-coupled-free-ride-and-igdrem.patch"

mkdir -p "$WORKDIR" "$DATA_DIR"
REPO="$WORKDIR/GLM-5.3-Flash-DGX-Sparks-1104"
if [ ! -d "$REPO/.git" ]; then
  git clone https://github.com/MiaAI-Lab/GLM-5.3-Flash-DGX-Sparks-1104.git "$REPO"
fi
git -C "$REPO" checkout "$UPSTREAM_COMMIT"

cp "$PATCH_SRC" "$REPO/patches/engine/0017-glm-cuda-coupled-free-ride-and-igdrem.patch"

cat > "$REPO/scripts/local.sh" <<EOF
export PATH="\$HOME/.local/bin:\$PATH"
WORKER="${WORKER}"
PORT=${PORT}
NCCL_PORT=${NCCL_PORT}
SERVED_NAME="GLM-5.3-Flash"
WORKER_WEIGHTS="rsync"
DATA_DIR="${DATA_DIR}"
ABLIT=0
DRAFTER="\${DRAFTER:-dflash2}"
PARALLEL=8
CONTEXT="auto"
KV="fp8"
DENSE="q8"
VISION=1
EXTRA_EOS="<|assistant|>"
HOST_CACHE_GIB=0
EOF
chmod +x "$REPO/scripts/local.sh"
echo "Staged 1104@${UPSTREAM_COMMIT} + Patch 0017 in ${REPO} (PORT=${PORT}, ABLIT=0)."
