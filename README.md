# dgx-spark-glm53-1000gbs-recipe

> **Status: Reference Lab Deployment Recipe (Validated on 2x DGX Sparks, Not Turnkey Yet)**
> These scripts are validated on our 2x NVIDIA DGX Spark (GB10, `sm_121a`, ConnectX-7 RoCE v2) lab pair and parameterized for other clusters. Review hostnames, RoCE interface names, ports, and storage paths before running on your own hardware.

This recipe deploys **stock non-abliterated `Mia-AiLab/GLM-5.3-Flash-EXL3-4bpw-TensorFold`** (1M context, native vision, TP=2) on port `:8898` with our **Patch `0017` Free-Ride Coalesced Top-K (`<288, 8>`)** kernel (`+12%` to `+38%` decode throughput, `12/12` quality parity, `0` Xids), paired with two ready-to-run drafter profiles:

1. **`profiles/glm53-dflash2-max.env` (Max Speed, Non-Commercial Research):** Uses optional `incoai/GLM-5.3-Flash-DFlash2` (`CC BY-NC-ND 4.0`, fetched directly by user from Hugging Face).
2. **`profiles/glm53-mtp-mit-clean.env` (Commercial-Clean MIT/Apache-2.0):** Uses only the base checkpoint's built-in Layer-45 `MTP` drafter (`DRAFTER=mtp`).

## Measured Performance (`2x DGX Spark GB10`, 1M Context, `0` Xids)

| Profile | `code200` | `prose200` | `raft` | `json384` | `vision_png` | `C4` agg | `C8` agg | Cold Prefill (90K) | Suite D (12-prompt) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Stock `1104` (`DFlash2`) | 54.39 | 38.24 | 39.08 | 66.48 | 63.46 | 69.13 | 83.96 | 1374.0 | 12/12 PASS |
| **Recipe `glm53-dflash2-max.env` (`Hybrid`)** | **67.12** (+23.4%) | **48.19** (+26.0%) | **53.88** (+37.9%) | **85.89** (+29.2%) | **81.62** (+28.6%) | **79.80** (+15.4%) | **94.05** (+12.0%) | **1375.4** | **12/12 PASS** |
| Stock `1104` (`MTP`, MIT-Clean) | 45.93 | 34.96 | 38.09 | 57.33 | 46.99 | 54.94 | 68.00 | - | 12/12 PASS |
| **Recipe `glm53-mtp-mit-clean.env` (`Hybrid`)** | **57.16** (+24.5%) | **44.44** (+27.1%) | **46.52** (+22.1%) | **63.77** (+11.2%) | **59.00** (+25.6%) | **65.34** (+18.9%) | **79.40** (+16.8%) | - | **12/12 PASS** |

*(Optional `Coal4` max-concurrency tuning in `profiles/glm53-dflash2-max.env` reached `74.05` `code200` and `104.28` `C8` with `12/12` Suite D parity; `Hybrid` is default for highest all-around geomean and Anchor Row-0 `anchor_min=6` fidelity.)*

## Quick Start (4 Steps)
```bash
# 1. Verify both DGX Sparks (Docker, NVIDIA runtime, >= 220 GiB free NVMe, RoCE v2)
WORKER="user@<WORKER_ROCE_IP>" bash scripts/01_preflight_2x_spark.sh

# 2. Clone pinned MiaAI-Lab/GLM-5.3-Flash-DGX-Sparks-1104 and stage Patch 0017
WORKER="user@<WORKER_ROCE_IP>" PORT=8898 bash scripts/02_setup_and_patch_1104.sh

# 3. Build & launch on :8898 (choose dflash2-max or mtp-mit-clean)
PROFILE=profiles/glm53-dflash2-max.env bash scripts/03_deploy_port8898.sh

# 4. Verify 12-prompt golden parity + Vision PNG + throughput
python3 scripts/04_verify_endpoint.py --base-url http://127.0.0.1:8898/v1 --model GLM-5.3-Flash --label verify --out verify.json
```

## Multi-Engine RAM Switching
On 2x 128 GiB DGX Sparks, only one TP2/DP2 model can occupy unified RAM at a time. See `scripts/switch_cluster_ram.sh` for a reference zero-disk-loss switcher (`docker stop` / mutual-exclusion launch) across co-located engines, and `integrations/llama-router-4way-spark.example.json` for sanitized 4-way routing metadata.
