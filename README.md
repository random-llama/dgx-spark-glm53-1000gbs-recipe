# dgx-spark-glm53-1000gbs-recipe

> **Status: Reference Lab Deployment Recipe (Validated on 2x DGX Sparks, Not Turnkey Yet)**
> These scripts are validated on our 2x NVIDIA DGX Spark (GB10, `sm_121a`, ConnectX-7 RoCE v2) lab pair and parameterized for other clusters. Review hostnames, RoCE interface names, ports, and storage paths before running on your own hardware.

This recipe deploys **stock non-abliterated `Mia-AiLab/GLM-5.3-Flash-EXL3-4bpw-TensorFold`** (1M context, native vision, TP=2, **zero weight transcoding**) on port `:8898` with our **`M1e` Overdrive Stack** (`HEAD=q4` + `DENSE=q4` + Patch `0017` Free-Ride Coalesced Top-K `<288, 8>` `CoalMax`), delivering **`+41%` to `+80%` decode speedups** over stock `1104`, **`+17%` to `+24%` faster thinking prose than Mia's published 2x Spark `1104` pair**, **`12/12` golden parity**, **`90/100` `Tool-Eval Hard`** (`109` scenarios, only `3` safety warnings), and **`0` Xids**.

Two ready-to-run drafter profiles are included:
1. **`profiles/glm53-dflash2-max.env` (Flagship Overdrive, Non-Commercial Research):** Uses optional `incoai/GLM-5.3-Flash-DFlash2` (`CC BY-NC-ND 4.0`, fetched directly by user from Hugging Face).
2. **`profiles/glm53-mtp-mit-clean.env` (Commercial-Clean MIT/Apache-2.0):** Uses only the base checkpoint's built-in Layer-45 `MTP` drafter (`DRAFTER=mtp`).

## v1.1.0 Update — `M2 Overdrive` (`HEAD=q8`, `DENSE=q8`, `PREFILL_SHARE=0.90`, `16 GiB` Cache)

`v1.1.0` upgrades the default profile to **`profiles/glm53-m2-default.env`** (with `profiles/glm53-m2-strict-bf16head.env` alongside), replacing `M1e`'s `q4` dense/head with `q8` (`-0.02151` nats lower NLL, matching `bf16` head within `0.00003` nats) while cutting Staggered C4 wall time by `4.7 s` and keeping `15/15` RigMark gates, `24/24` needles, and `11/12` Quality (`go-transfer-ledger` fixed `False -> True`):

| Metric (`2x DGX Spark`, `1M` Context, `0` Xids, `0` Skipped SSE) | `v1.0.0` (`M1e`, `q4` head/dense) | **`v1.1.0` (`M2 Overdrive`, `q8` head/dense)** | Delta |
|---|---:|---:|---:|
| **SparkModelBench Overall NLL (`51,248` tokens)** | `1.07923` | **`1.05772`** *(bf16 head ref: `1.05769`)* | **`-0.02151` nats** |
| **RigMark Gates / Quality / 2-Hop Needles** | `15/15` / `11/12` / `24/24` | **`15/15` / `11/12` (`go-transfer-ledger` PASS) / `24/24`** | **Fixed** |
| **Staggered C4 (`4x16K`, `PREFILL_SHARE=0.90`)** | `74.55 s` | **`69.85 s`** | **`-4.70 s` faster** |
| **47K Warm Prefix Replay (`16 GiB` Cache, `CACHE_FIRST=1`)** | `32.19 s` cold | **`261.1 ms` warm** (`47,104` cached tok) | **`123x` speedup** |
| **Local ReceiptBench v0.3.0 (`36/36 PASS`, `calibrated`)** | — | **`C1 50.2` / `C4 74.3` / `TTFT 306 ms` / `Tool-Eval 89.0`** | **`32K` warm `1,158 ms` (`18.1x`)** |

*(Note: Upstream `TensorFold 1.3.0 / 1104` leaves `TF_GLM_W8A8` unimplemented, so cold EXL3 4-bit prefill stays at native `~1,440–1,465 tok/s`.)*

## ReceiptBench Certified (`32/32` Checks PASS, `Harness-valid`, `0` Xids)

- **Live ReceiptBench Receipt:** https://receiptbench.dev/run/9c1dc13a-1b2a-4392-b653-34fd852b9cdf ([PR #11](https://huggingface.co/datasets/receiptbench/results/discussions/11))
- **Run ID:** `9c1dc13a-1b2a-4392-b653-34fd852b9cdf` (Spec v0.1, `submitter: randomllama`, `quant: EXL3-4bpw-M1e`, signed & published `32/32`)
- **Model:** `Mia-AiLab/GLM-5.3-Flash-EXL3-4bpw-TensorFold@76c0b5173166` + `incoai/GLM-5.3-Flash-DFlash2@bf582e4eacc1`
- **Profile:** `profiles/glm53-dflash2-max.env` (`M1e` Overdrive: `HEAD=q4`, `DENSE=q4`, Patch `0017` `CoalMax`)

| ReceiptBench Certified Metric (`result.json`) | Run 1 (`bf16/q8` baseline) | **Certified Run 2 (`M1e` Overdrive)** | Gain |
|---|---:|---:|---:|
| **`c1_draftable_toks`** *(decode med: `79.24`)* | `31.83 tok/s` | **`69.67 tok/s`** | **`+118.9%` (2.19x)** |
| **`c1_adversarial_toks`** *(decode med: `45.93`)* | `16.64 tok/s` | **`45.02 tok/s`** | **`+170.6%` (2.71x)** |
| **`c4_agg_toks`** *(decode med: `30.61`)* | `65.04 tok/s` | **`94.86 tok/s`** | **`+45.8%`** |
| **`c8_agg_toks`** *(decode med: `19.19`)* | `86.56 tok/s` | **`120.32 tok/s`** | **`+39.0%`** |
| **`ttft_ms_p50`** | `353.0 ms` | **`309.0 ms`** | **`-12.5%` faster** |
| **`Tool-Eval Hard` (`no_think` / `think`)** | `89.0 / 89.0` | **`91.0 / 91.0`** | **`+2.0 / +2.0 pts`** |
| **Errors / Kernel Xids / Validation** | `0 / 0 / 31 of 32` | **`0 / 0 / 32 of 32 PASS (Harness-valid)`** | **Certified** |

## SparkDash Quality Benchmark (Dec 11, 2026, `M1e` Overdrive Default Profile)

- **Overall:** **`97.7%`** (`95% CI 96.8-98.5`, mean of category %, default profile)
- **Harness:** [`MiaAI-Lab/sparkDash`](https://github.com/MiaAI-Lab/sparkDash), engine `tensorfold 1.3.0`, prompt logprobs yes (`K <= 20`), `temp 0`, `seed fixed`, `suite v2`, `scoring v4`, `concurrency 4`
- **Scope:** `6` categories, `1,238` items, completed in `3h 35m` (`215m 34s`)
- **Profile:** `profiles/glm53-dflash2-max.env` (`M1e` Overdrive: `HEAD=q4`, `DENSE=q4`, Patch `0017` `CoalMax`)

| Category | Score | `95% CI` | Correct / Scored | Detail |
|---|---:|---:|---:|---|
| **QA** | **`95.3%`** | `90.7-97.7` | `143/150` | |
| **Reasoning** | **`100.0%`** | `98.1-100.0` | `200/200` | mean `280` tok, `0` hit `max_tokens` |
| **Arithmetic chain** | **`97.0%`** | `93.6-98.6` | `194/200` | steps `2954/3000` = `98.5%`, mean `816` tok, `0` hit `max_tokens` |
| **State tracking** | **`98.5%`** | `95.6-99.5` | `191/194` | people `964/970` = `99.4%`, coverage `97.0%`, budgeted `95.5%`, mean `4,289` tok, `6` hit `max_tokens` |
| **GSM8K (Platinum)** | **`99.5%`** | `97.0-99.9` | `187/188` | mean `236` tok, `0` hit `max_tokens` |
| **MMLU-Pro** | **`95.9%`** | `92.5-97.9` | `213/222` | coverage `74.0%`, budgeted `71.0%`, mean `2,212` tok, `78` hit `max_tokens` |

> **Truncation caveat:** On **State tracking** (`6` replies) and **MMLU-Pro** (`78` replies), replies that hit `max_tokens` before answering are left out of the finished-reply score above. **Coverage** is the share of items that finished, and the **budgeted** rate counts every truncated reply as failed: `95.5%` for State tracking and `71.0%` for MMLU-Pro. The `1,238` items run are the scored replies plus these `84` truncated replies (`150 + 200 + 200 + 194 + 188 + 222 + 6 + 78`).

## SparkModelBench Submission (`Enntity/sparkmodelbench`)

- **Pull Request:** https://github.com/Enntity/sparkmodelbench/pull/80 (slug: `glm-beastllama-m1e-overdrive-tp2`, all 7 lanes, `0` errors, `0` Xids, `0` RoCE hangs)
- **SparkIndex Highlights:** **`81.1`** overall (**`12.0/12.0` #1 Decode pillar** and **`8.0/8.0` #1 Concurrency pillar** across all `GLM-5.3-Flash` entries)
- **Decode (`15/15` gates PASS):** Code **`89.0 tok/s`** · Prose **`49.8 tok/s`** · Structured **`118.7 tok/s`**
- **Concurrency:** C1 **`70.2`** · C2 **`98.1`** · C4 **`122.1`** · C8 **`145.1 tok/s`** agg
- **RigMark Quality:** **`11/12`** (`security-boundary`, `statement-redact`, `go-worker-pool` all PASS; sole miss was `gofmt: false` on `go-transfer-ledger` while all functional tests passed)
- **2-Hop Needles (16K–128K):** **`24/24` (`100.0%`)**
- **Distribution Fidelity:** Supported across all `51,248` tokens (`1.07923` overall NLL · `1.55500` short · `0.71039` 32K · `0` non-finite)
- **Staggered C4:** **`74.55s`** median wall · **`1.79–1.84s`** max visible stall gap (`3/3` full streams)
- **Cold Prefill (8K → 256K):** `1,423` → `1,471` → `1,478` → `1,434` → `1,409 tok/s`

## Measured Lab Performance (`2x DGX Spark GB10`, 1M Context, Vision ON, `0` Xids)

| Profile | `code200` | `prose200` | `prose512` | `raft` | `json384` | `c1_prose_think` | `C4` agg | `C8` agg | Cold Prefill (90K) | Suite D | Tool-Eval Hard |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Stock `1104` (`L0`, `DFlash2`) | 54.39 | 38.24 | 33.47 | 39.08 | 66.48 | 37.68 *(Mia: 47.8)* | 69.13 | 83.96 | 1374.0 | 12/12 | 89 / 100 *(R2)* |
| **`M1e` Flagship (`glm53-dflash2-max.env`)** | **87.85** (+61.5%) | **62.10** (+62.4%) | **48.85** (+46.0%) | **64.41** (+64.8%) | **97.84** (+47.2%) | **55.97** (+48.5%) | **102.87** (+48.8%) | **118.18** (+40.8%) | **1399.5** | **12/12** | **90 / 100** |
| `M1d` Alt (`Coal3`, `anchor=4`) | **97.73** (+79.7%) | 59.15 (+54.7%) | 45.53 (+36.0%) | 64.37 (+64.7%) | 94.84 (+42.7%) | 55.57 (+47.5%) | 93.99 (+36.0%) | 117.82 (+40.3%) | **1403.4** | **12/12** | - |
| `M2f` Optional (`EAQ-3.21 + Coal3`, `4.20M` KV) | 93.73 (+72.3%) | **68.37** (+78.8%) | 47.30 (+41.3%) | 63.27 (+61.9%) | 90.74 (+36.5%) | **59.43** (+57.7%) | 95.97 (+38.8%) | 115.54 (+37.6%) | 1400.2 | **12/12** | - |
| Stock `1104` (`MTP`, MIT-Clean) | 45.93 | 34.96 | 34.15 | 38.09 | 57.33 | - | 54.94 | 68.00 | - | 12/12 | - |
| `R2` `MTP` Baseline (`Hybrid`, `q8`) | 57.16 (+24.5%) | 44.44 (+27.1%) | 37.23 (+9.0%) | 46.52 (+22.1%) | 63.77 (+11.2%) | - | 65.34 (+18.9%) | 79.40 (+16.8%) | - | **12/12** | - |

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

## Multi-Session / Heavy Agent Load Tuning (Optional)
The certified ReceiptBench profile (`profiles/glm53-dflash2-max.env`) uses `KV_SHARD=0` and `PROMPT_CACHE_GIB=6` for peak single-run decode. When serving 5+ simultaneous long-context agent sessions (32K–135K prompts each), a 6 GiB prompt cache can evict active sessions and trigger cold re-prefill stalls. For heavy multi-session production workloads, set:

```bash
export KV_SHARD=1                # Shard FP8 KV across both Sparks (1.54M KV tokens in 5.55 GiB/rank, keeps 1M ctx)
export CACHE_FIRST=1
export PROMPT_CACHE_GIB=16       # 2.7x larger hot GPU prompt cache (~10+ concurrent agent sessions)
export MEMORY_RESERVE_GIB=8.0    # Extra OS headroom on rank 0 to avoid swap pressure
export PREFILL_SHARE=0.50        # Give active decoders equal GPU time beside cold prefills
export PREFILL_BUDGET=2048       # Half-sized prefill chunks to cut decode tail latency
```

*(Note: TensorFold's disk `--learn-conversations` (`LEARN_GIB`) does not support GLM on CUDA; allocate headroom to `PROMPT_CACHE_GIB` in unified GPU RAM instead.)*

## Multi-Engine RAM Switching
On 2x 128 GiB DGX Sparks, only one TP2/DP2 model can occupy unified RAM at a time. See `scripts/switch_cluster_ram.sh` for a reference zero-disk-loss switcher (`docker stop` / mutual-exclusion launch) across co-located engines, and `integrations/llama-router-4way-spark.example.json` for sanitized multi-engine routing metadata.
