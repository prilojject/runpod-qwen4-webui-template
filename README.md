# Qwen4-35B-A3B Uncensored — llama.cpp + Open WebUI (RunPod Pod template)

Zero-config private chat: deploy the template, wait for the model to download, open the chat. Nothing to configure.

- **Model:** [AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF](https://huggingface.co/AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF) (revision `v6`, `AD-Q4_K_M`, 38.6 GB, + Repair LoRA as recommended by the authors). Apache-2.0.
- **Inference:** [llama.cpp](https://github.com/ggml-org/llama.cpp) `llama-server` (CUDA, all layers on GPU, flash attention, 64k context per chat slot, 2 slots).
- **UI:** [Open WebUI](https://github.com/open-webui/open-webui) 0.14, pre-wired to the local model.
- **Image:** `ghcr.io/prilojject/runpod-qwen4-webui:latest` (built by GitHub Actions from this repo).

## Quick start on RunPod

**Deploy:** https://console.runpod.io/deploy?template=q8na8ssisb

Tested 15.12.2026 on 1x A40 48 GB: ~95 tokens/s generation, ~2,600 tokens/s prompt processing (18.7k-token prompt), first boot (38.6 GB download + load) about 2 minutes.

1. Deploy the template (link in the RunPod template page) on a **48 GB GPU** (RTX A6000, A40, L40S, RTX 6000 Ada) or bigger.
2. Open **Connect → HTTP 8080**. The chat UI loads immediately; the model appears in the model list after the first-boot download (~39 GB, usually 5–15 min) and load (~1 min). Restarts reuse the files in `/workspace`.
3. The first account you create becomes the **admin**. Sign up right away — later sign-ups need admin approval.

OpenAI-compatible API (for scripts, SillyTavern, n8n, etc.): **HTTP 8000**, `https://<POD_ID>-8000.proxy.runpod.net/v1`, model name `qwen4-35b-a3b-uncensored`. Set `LLAMA_API_KEY` to protect it.

```bash
curl https://<POD_ID>-8000.proxy.runpod.net/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model":"qwen4-35b-a3b-uncensored","messages":[{"role":"user","content":"Hello!"}]}'
```

Progress and logs: `/workspace/logs/status.txt`, `download.log`, `llama-server.log`, `open-webui.log` (web terminal or SSH).

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `MODEL_REPO` | `AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF` | Any Hugging Face GGUF repo |
| `MODEL_REVISION` | `v6` | Branch / tag / commit |
| `MODEL_INCLUDE` | `*-AD-Q4_K_M-*.gguf` | Glob of the GGUF file(s); e.g. `*-AD-Q5_K_M-*.gguf` (80 GB GPU), `*-AD-IQ4_XS-*.gguf` |
| `LORA_FILE` | `Qwen4-35B-A3B-Uncensored-Repair-LoRA.gguf` | Set empty to disable |
| `MMPROJ_FILE` | empty | e.g. `mmproj-Qwen4-35B-A3B-F16.gguf` for image input (experimental) |
| `CTX_SIZE` | `65536` | Context per chat slot |
| `PARALLEL` | `2` | Concurrent requests (slots) |
| `LLAMA_API_KEY` | empty | Bearer key for port 8000 (Open WebUI is wired automatically) |
| `SAMPLING_ARGS` | `--temp 0.7 --top-k 20 --top-p 0.9 --min-p 0` | Default sampling |
| `LLAMA_EXTRA_ARGS` | empty | Extra `llama-server` flags |
| `HF_TOKEN` | empty | Only needed for gated/private repos |
| `WEBUI_AUTH` | Open WebUI default (on) | `False` = single-user mode without login (only for private use!) |

To use another model, e.g. the official Qwen4: `MODEL_REPO=unsloth/Qwen4-35B-A3B-GGUF`, `MODEL_REVISION=main`, `MODEL_INCLUDE=*Q4_K_M*.gguf`, `LORA_FILE=` (empty).

## Notes

- Uncensored model: you are responsible for how you use it and for complying with laws and the RunPod terms of service.
- Storage: put `/workspace` on the pod volume (template default 60 GB) so the model is downloaded only once.
- Build: `.github/workflows/build.yml` builds the image on GitHub Actions (no GPU needed).

License: MIT (this repo). Model and software keep their own licenses.
