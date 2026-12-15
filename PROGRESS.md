# Progress log (times BKK, UTC+7)

- 2026-12-15 19:14 — baseline RunPod balance $52.01, 0 pods, 0 volumes. Budget cap $5.
- 2026-12-15 19:30 — model chosen: AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF @ v6, AD-Q4_K_M (2 shards, 24.5 GB + 14.1 GB = 38.6 GB) + Repair LoRA (4 MB). GGUF arch qwen4exp; supported in llama.cpp (image tag server-cuda-b13258, 2026-12-14).
- 2026-12-15 19:35 — repo scaffold: Dockerfile (llama.cpp server-cuda-b13331 + Open WebUI 0.14.0 in uv venv, CPU torch), start.sh, GHA build to ghcr.io/prilojject/runpod-qwen4-webui. No GPU spend yet ($0.00).
- 2026-12-15 19:33 — image ghcr.io/prilojject/runpod-qwen4-webui:latest built in GHA (public). Community A6000/A40/L40 out of stock; deployed test pod 70525wxdiymrou RTX A6000 SECURE $0.69/h, 60 GB volume. Balance before: $52.01.
- 2026-12-15 19:49 — run 1 (pod 70525wxdiymrou) FAILED: hf CLI 2.x takes one pattern per --include, so only the LoRA downloaded; pod terminated after ~14 min. Balance $51.85 (spent $0.16). Fix: repeated --include + check + progress log every 60s; tini -s. Rebuilding image.
- 2026-12-15 19:55 — run 2: pod ktqsw9wefu6vd8 A40 SECURE $0.59/h (community out of stock), image :e6315f8. Balance before $51.83.
- 2026-12-15 19:58 — run 2 OK: download 38.6 GB in 32 s, llama-server ready ~1.5 min after boot. /v1/models OK; chat (thinking) 95.5 tok/s gen; no-think 94.2 tok/s; 18,721-token prompt: 2,579 tok/s pp, 71 tok/s gen, correct answer (needle 777). Open WebUI: GET / 200, signup -> admin, /api/models lists qwen4-35b-a3b-uncensored, /api/chat/completions answered. Outputs in tests/run2-*.
- 2026-12-15 19:59 — pod ktqsw9wefu6vd8 terminated. Template saved PUBLIC: id q8na8ssisb, https://console.runpod.io/deploy?template=q8na8ssisb (template/runpod-template.json, template/saved.json).
- 2026-12-15 20:00 — balance $51.80 (start $52.01) => total spend ≈ $0.21. 0 pods, 0 volumes. STOP: waiting for user's command.
