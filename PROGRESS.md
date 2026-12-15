# Progress log (times BKK, UTC+7)

- 2026-12-15 19:14 — baseline RunPod balance $52.01, 0 pods, 0 volumes. Budget cap $5.
- 2026-12-15 19:30 — model chosen: AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF @ v6, AD-Q4_K_M (2 shards, 24.5 GB + 14.1 GB = 38.6 GB) + Repair LoRA (4 MB). GGUF arch qwen4exp; supported in llama.cpp (image tag server-cuda-b13258, 2026-12-14).
- 2026-12-15 19:35 — repo scaffold: Dockerfile (llama.cpp server-cuda-b13331 + Open WebUI 0.14.0 in uv venv, CPU torch), start.sh, GHA build to ghcr.io/prilojject/runpod-qwen4-webui. No GPU spend yet ($0.00).
