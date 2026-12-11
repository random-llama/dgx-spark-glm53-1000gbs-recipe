#!/usr/bin/env bash
# Preflight-guarded ReceiptBench Certified runner for GLM-5.3-Flash (:8898).
# Prevents wasting a 50-minute run on submitter/auth mismatches, dirty ports, or bad --out paths.
set -euo pipefail

BASE_URL="${BASE_URL:-http://127.0.0.1:8898/v1}"
PORT="${PORT:-8898}"
SERVED_NAME="${SERVED_NAME:-GLM-5.3-Flash}"
MODEL_REPO="${MODEL_REPO:-Mia-AiLab/GLM-5.3-Flash-EXL3-4bpw-TensorFold}"
DRAFT_REPO="${DRAFT_REPO:-incoai/GLM-5.3-Flash-DFlash2}"
MODEL_DIR="${MODEL_DIR:-/path/to/glm53-lab/data/model}"
DFLASH2_DIR="${DFLASH2_DIR:-/path/to/glm53-lab/data/dflash2}"
RECIPE_URL="${RECIPE_URL:-https://github.com/random-llama/dgx-spark-glm53-1000gbs-recipe}"
OUT_BUNDLE="${OUT_BUNDLE:-./receiptbench_glm53_certified.rbz}"
DO_SUBMIT="${DO_SUBMIT:-0}"

# 1. Resolve exact Hugging Face username BEFORE burning 50 minutes (prevents submitter mismatch!)
if [[ -z "${SUBMITTER:-}" ]]; then
  if command -v hf >/dev/null 2>&1; then
    SUBMITTER="$(hf auth whoami 2>/dev/null | head -n 1 | awk '{print $1}' || true)"
  elif command -v huggingface-cli >/dev/null 2>&1; then
    SUBMITTER="$(huggingface-cli whoami 2>/dev/null | head -n 1 | awk '{print $1}' || true)"
  fi
fi
if [[ -z "${SUBMITTER:-}" ]]; then
  echo "ERROR: Could not detect Hugging Face username. Run 'hf auth login' or set SUBMITTER=<hf_username>." >&2
  exit 1
fi
# If hf CLI is installed, enforce exact match between SUBMITTER and saved HF login
if command -v hf >/dev/null 2>&1; then
  HF_USER="$(hf auth whoami 2>/dev/null | head -n 1 | awk '{print $1}' || true)"
  if [[ -n "$HF_USER" && "$HF_USER" != "$SUBMITTER" ]]; then
    echo "ERROR: SUBMITTER='$SUBMITTER' does not match logged-in HF user '$HF_USER'." >&2
    echo "       ReceiptBench rejects uploads when submitter != PR author. Set SUBMITTER='$HF_USER'." >&2
    exit 1
  fi
fi
echo "[preflight] Submitter verified: $SUBMITTER"

# 2. Guard --out path (must NOT be an existing directory)
if [[ -d "$OUT_BUNDLE" ]]; then
  echo "ERROR: OUT_BUNDLE='$OUT_BUNDLE' is an existing directory; must be a file path." >&2
  exit 1
fi
mkdir -p "$(dirname "$OUT_BUNDLE")"

# 3. Verify live endpoint health & no external traffic competing on the port
curl -sf "http://127.0.0.1:${PORT}/health" >/dev/null || {
  echo "ERROR: Endpoint http://127.0.0.1:${PORT}/health is not responding." >&2
  exit 1
}
EXT_CONNS="$(ss -tn state established "sport = :${PORT}" 2>/dev/null | awk 'NR>1 && $5 !~ /^127\.0\.0\.1:/ && $5 !~ /^\[::1\]:/' | wc -l || echo 0)"
if [[ "${EXT_CONNS}" -gt 0 ]]; then
  echo "ERROR: Detected ${EXT_CONNS} external connection(s) on port :${PORT}. Stop background gateways/routers first to keep repeat noise <= 10%." >&2
  exit 1
fi
echo "[preflight] Endpoint :${PORT} healthy and clean-room idle."

# 4. Auto-read pinned commit revisions if present
MODEL_REV="${MODEL_REV:-$(cat "$MODEL_DIR/.revision" 2>/dev/null || true)}"
DRAFT_REV="${DRAFT_REV:-$(cat "$DFLASH2_DIR/.revision" 2>/dev/null || true)}"

ARGS=(
  --base-url "$BASE_URL"
  --model-repo "$MODEL_REPO"
  --served-model "$SERVED_NAME"
  --recipe-url "$RECIPE_URL"
  --engine "other"
  --engine-version "TensorFold 1.3.0 (81de26f6 + 1104 + Patch 0017)"
  --quant "EXL3-4bpw (HEAD=q4, DENSE=q4, CoalMax)"
  --cooling "${COOLING:-stock chassis air}"
  --cable "${CABLE:-200GbE QSFP112 ConnectX-7 RoCE v2 DAC}"
  --hardware-class "${HARDWARE_CLASS:-spark-2x}"
  --nodes "${NODES:-2}"
  --parallelism "${PARALLELISM:-TP2}"
  --interconnect "${INTERCONNECT:-ConnectX-7 200GbE RoCE v2}"
  --container "${CONTAINER:-glm53-spark}"
  --context-window "${CONTEXT_WINDOW:-1048576}"
  --draft-model-repo "$DRAFT_REPO"
  --spec-decoding "draft"
  --submitter "$SUBMITTER"
  --out "$OUT_BUNDLE"
)
[[ -n "$MODEL_REV" ]] && ARGS+=(--revision "$MODEL_REV")
[[ -n "$DRAFT_REV" ]] && ARGS+=(--draft-model-revision "$DRAFT_REV")

uvx --from "receiptbench[hub]" receiptbench run "${ARGS[@]}" </dev/null
uvx --from "receiptbench[hub]" receiptbench validate "$OUT_BUNDLE"

if [[ "$DO_SUBMIT" == "1" ]]; then
  uvx --from "receiptbench[hub]" receiptbench submit "$OUT_BUNDLE"
else
  uvx --from "receiptbench[hub]" receiptbench submit "$OUT_BUNDLE" --check
  echo "Ready to upload: uvx --from \"receiptbench[hub]\" receiptbench submit \"$OUT_BUNDLE\""
fi
