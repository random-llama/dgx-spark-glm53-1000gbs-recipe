# Third-Party Licenses & Weight Separation

This repository contains **only original Apache-2.0 scripts, patches, CUDA headers, and JSON benchmark receipts**. No model weights or drafter binaries are included or redistributed.

| Component | Source | License | Commercial Use |
|---|---|---|---|
| Patch `0017`, `moe_coupled_routing.cuh`, deployment scripts | Random Llama Software, LLC | Apache-2.0 | Yes |
| TensorFold `81de26f6` + `1104` patches `0001..0016` | MiaAI-Lab / TensorFold | Upstream repo license | See upstream |
| `Mia-AiLab/GLM-5.3-Flash-EXL3-4bpw-TensorFold` | Hugging Face (fetched at deploy) | Upstream model license | See model card |
| Built-in `MTP` drafter (`DRAFTER=mtp`, Layer 45) | Included in base checkpoint | Same as base checkpoint | Yes (`glm53-mtp-mit-clean.env`) |
| Optional `incoai/GLM-5.3-Flash-DFlash2` (`DRAFTER=dflash2`) | Hugging Face (fetched at deploy) | **CC BY-NC-ND 4.0** | **Non-commercial only** |

For commercial or strictly permissive deployments, use `profiles/glm53-mtp-mit-clean.env` (`DRAFTER=mtp`), which achieves **+11.2% to +27.1%** speedup over stock MTP with `12/12` quality parity and zero `CC BY-NC-ND` dependencies.
