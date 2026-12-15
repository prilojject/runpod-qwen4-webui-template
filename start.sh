#!/usr/bin/env bash
# Starts llama-server (OpenAI API, port 8000) and Open WebUI (port 8080).
# Everything persistent lives under /workspace (models, chats, logs).
set -uo pipefail

MODEL_REPO="${MODEL_REPO:-AtomicChat/Qwen4-35B-A3B-Uncensored-GGUF}"
MODEL_REVISION="${MODEL_REVISION:-v6}"
MODEL_INCLUDE="${MODEL_INCLUDE:-*-AD-Q4_K_M-*.gguf}"
LORA_FILE="${LORA_FILE-Qwen4-35B-A3B-Uncensored-Repair-LoRA.gguf}"
MMPROJ_FILE="${MMPROJ_FILE:-}"
MODEL_ALIAS="${MODEL_ALIAS:-qwen4-35b-a3b-uncensored}"
CTX_SIZE="${CTX_SIZE:-65536}"
PARALLEL="${PARALLEL:-2}"
LLAMA_PORT="${LLAMA_PORT:-8000}"
WEBUI_PORT="${WEBUI_PORT:-8080}"
LLAMA_API_KEY="${LLAMA_API_KEY:-}"
SAMPLING_ARGS="${SAMPLING_ARGS:---temp 0.7 --top-k 20 --top-p 0.9 --min-p 0}"
LLAMA_EXTRA_ARGS="${LLAMA_EXTRA_ARGS:-}"
WS="${WORKSPACE_DIR:-/workspace}"
MODEL_DIR="${MODEL_DIR:-$WS/models/${MODEL_REPO//\//__}/$MODEL_REVISION}"
LOG_DIR="$WS/logs"
mkdir -p "$MODEL_DIR" "$LOG_DIR" "$WS/open-webui" "$WS/.cache"
STATUS="$LOG_DIR/status.txt"
status() { echo "$(date -u '+%F %T UTC') $*" | tee -a "$STATUS"; }

# --- optional SSH (RunPod injects PUBLIC_KEY) ---
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
  ssh-keygen -A >/dev/null 2>&1; /usr/sbin/sshd || true
fi

nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null | tee -a "$STATUS"

# --- Open WebUI starts right away (model shows up when llama-server is ready) ---
export HF_HOME="$WS/.cache/huggingface"
export DATA_DIR="$WS/open-webui"
if [ ! -f "$DATA_DIR/.secret_key" ]; then head -c 32 /dev/urandom | base64 > "$DATA_DIR/.secret_key"; fi
export WEBUI_SECRET_KEY="${WEBUI_SECRET_KEY:-$(cat "$DATA_DIR/.secret_key")}"
export OPENAI_API_BASE_URL="http://127.0.0.1:$LLAMA_PORT/v1"
export OPENAI_API_KEY="${LLAMA_API_KEY:-none}"
export ENABLE_OLLAMA_API="${ENABLE_OLLAMA_API:-False}"
export DEFAULT_MODELS="${DEFAULT_MODELS:-$MODEL_ALIAS}"
export WEBUI_NAME="${WEBUI_NAME:-Qwen4 Uncensored Chat}"
export ANONYMIZED_TELEMETRY=False DO_NOT_TRACK=True SCARF_NO_ANALYTICS=True
( cd "$DATA_DIR" && exec open-webui serve --host 0.0.0.0 --port "$WEBUI_PORT" ) >> "$LOG_DIR/open-webui.log" 2>&1 &
status "open-webui starting on :$WEBUI_PORT"

# --- download model (resumable, skipped when already present) ---
export HF_XET_HIGH_PERFORMANCE=1
dl() {
  local t0=$(date +%s) args=()
  for pat in "$@"; do args+=(--include "$pat"); done
  status "downloading $MODEL_REPO@$MODEL_REVISION ($*) -> $MODEL_DIR"
  ( while sleep 60; do status "download progress: $(du -sh "$MODEL_DIR" 2>/dev/null | cut -f1) on disk"; done ) & local mon=$!
  for i in 1 2 3 4 5; do
    if hf download "$MODEL_REPO" --revision "$MODEL_REVISION" --local-dir "$MODEL_DIR" "${args[@]}" >> "$LOG_DIR/download.log" 2>&1 \
       && [ -n "$(find "$MODEL_DIR" -name "$MODEL_INCLUDE" -print -quit)" ]; then break; fi
    status "download attempt $i failed (tail: $(tail -c 300 "$LOG_DIR/download.log" | tr '\n' ' ')), retrying in 15s"; sleep 15
  done
  kill $mon 2>/dev/null
  status "download step done in $(( $(date +%s) - t0 ))s, $(du -sh "$MODEL_DIR" | cut -f1) on disk"
}
inc=("$MODEL_INCLUDE")
[ -n "$LORA_FILE" ] && inc+=("$LORA_FILE")
[ -n "$MMPROJ_FILE" ] && inc+=("$MMPROJ_FILE")
dl "${inc[@]}"

MAIN=$(find "$MODEL_DIR" -name "$(echo "$MODEL_INCLUDE" | sed 's/\.gguf$//')*00001-of-*.gguf" | sort | head -1)
[ -z "$MAIN" ] && MAIN=$(find "$MODEL_DIR" -name "$MODEL_INCLUDE" | sort | head -1)
if [ -z "$MAIN" ]; then status "ERROR: no GGUF matching $MODEL_INCLUDE in $MODEL_DIR"; sleep infinity; fi
status "model file: $MAIN ($(du -sh "$MODEL_DIR" | cut -f1) on disk)"

ARGS=(-m "$MAIN" --host 0.0.0.0 --port "$LLAMA_PORT" --alias "$MODEL_ALIAS"
      -c $(( CTX_SIZE * PARALLEL )) -np "$PARALLEL" -ngl 999 -fa on --jinja --metrics)
[ -n "$LORA_FILE" ] && [ -f "$MODEL_DIR/$LORA_FILE" ] && ARGS+=(--lora "$MODEL_DIR/$LORA_FILE")
[ -n "$MMPROJ_FILE" ] && [ -f "$MODEL_DIR/$MMPROJ_FILE" ] && ARGS+=(--mmproj "$MODEL_DIR/$MMPROJ_FILE")
[ -n "$LLAMA_API_KEY" ] && ARGS+=(--api-key "$LLAMA_API_KEY")
# shellcheck disable=SC2206
ARGS+=($SAMPLING_ARGS $LLAMA_EXTRA_ARGS)

status "starting llama-server on :$LLAMA_PORT ctx/slot=$CTX_SIZE slots=$PARALLEL"
while true; do
  /app/llama-server "${ARGS[@]}" >> "$LOG_DIR/llama-server.log" 2>&1
  status "llama-server exited with code $?, restarting in 10s (see $LOG_DIR/llama-server.log)"
  sleep 10
done
