#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
MANIFEST="${PORTABLELM_OFFLINE_MANIFEST:-$SCRIPT_DIR/models/portablelm-offline-model.json}"
RUNTIME_DIR="$ROOT_DIR/.portablelm-runtime"
mkdir -p "$RUNTIME_DIR"

json_get() {
  /usr/bin/python3 - "$MANIFEST" "$1" <<'PY'
import json, sys
obj=json.load(open(sys.argv[1], encoding='utf-8'))
cur=obj
for part in sys.argv[2].split('.'):
    cur=cur[part]
print(cur)
PY
}

MODEL_FILE="${PORTABLELM_GGUF_FILE:-$(json_get filename)}"
MODEL_PATH="${PORTABLELM_GGUF_PATH:-$ROOT_DIR/Models/gguf/$MODEL_FILE}"
LLAMA_SERVER="${PORTABLELM_LLAMA_SERVER:-$ROOT_DIR/Shared/bin/llama.cpp/macos-arm64/bin/llama-server}"
LLAMA_HOST="${PORTABLELM_LLAMA_HOST:-127.0.0.1}"
LLAMA_PORT="${PORTABLELM_LLAMA_PORT:-8080}"
CTX_SIZE="${PORTABLELM_LLAMA_CTX:-8192}"
GPU_LAYERS="${PORTABLELM_LLAMA_GPU_LAYERS:-999}"
THREADS="${PORTABLELM_LLAMA_THREADS:-}"

if [ ! -f "$MODEL_PATH" ]; then
  cat >&2 <<MSG
ERROR: GGUF model is missing:
  $MODEL_PATH

Run while online first:
  bash Packaging/download-portablelm-offline-assets.sh
MSG
  exit 1
fi

if [ ! -x "$LLAMA_SERVER" ]; then
  cat >&2 <<MSG
ERROR: llama-server is missing or not executable:
  $LLAMA_SERVER

Run while online first:
  bash Packaging/download-portablelm-offline-assets.sh
MSG
  exit 1
fi

LLAMA_LOG="$RUNTIME_DIR/llama-server.log"
PORTABLELM_LOG="$RUNTIME_DIR/portablelm-offline.log"
LLAMA_PID_FILE="$RUNTIME_DIR/llama-server.pid"

cleanup() {
  if [ -f "$LLAMA_PID_FILE" ]; then
    pid="$(cat "$LLAMA_PID_FILE" 2>/dev/null || true)"
    if [ -n "${pid:-}" ]; then
      kill "$pid" >/dev/null 2>&1 || true
      wait "$pid" >/dev/null 2>&1 || true
    fi
  fi
}
trap cleanup EXIT INT TERM

args=("$LLAMA_SERVER" "--host" "$LLAMA_HOST" "--port" "$LLAMA_PORT" "--model" "$MODEL_PATH" "--ctx-size" "$CTX_SIZE" "--n-gpu-layers" "$GPU_LAYERS")
if [ -n "$THREADS" ]; then
  args+=("--threads" "$THREADS")
fi

echo "Starting offline llama.cpp server..."
echo "  model: $MODEL_PATH"
echo "  listen: http://$LLAMA_HOST:$LLAMA_PORT"
echo "  log: $LLAMA_LOG"
"${args[@]}" > "$LLAMA_LOG" 2>&1 &
echo $! > "$LLAMA_PID_FILE"

ready=0
# Model load can exceed 90s when running from a slow USB/external drive (a 3GB
# GGUF off USB takes ~90s on Apple Silicon, right at the old deadline — when it
# crossed, this script exited and chat_server.py/the UI never started). Allow
# generous headroom; override with PORTABLELM_READY_TIMEOUT (seconds).
READY_TIMEOUT="${PORTABLELM_READY_TIMEOUT:-300}"
for _ in $(seq 1 "$READY_TIMEOUT"); do
  if curl -fsS --max-time 2 "http://$LLAMA_HOST:$LLAMA_PORT/health" >/dev/null 2>&1 || \
     curl -fsS --max-time 2 "http://$LLAMA_HOST:$LLAMA_PORT/v1/models" >/dev/null 2>&1; then
    ready=1
    break
  fi
  if ! kill -0 "$(cat "$LLAMA_PID_FILE")" >/dev/null 2>&1; then
    echo "ERROR: llama-server exited before becoming ready. Log follows:" >&2
    sed -n '1,160p' "$LLAMA_LOG" >&2 || true
    exit 1
  fi
  sleep 1
done

if [ "$ready" != 1 ]; then
  echo "ERROR: llama-server did not become ready. Log follows:" >&2
  sed -n '1,220p' "$LLAMA_LOG" >&2 || true
  exit 1
fi

export PORTABLELM_OLLAMA_HOST="http://$LLAMA_HOST:$LLAMA_PORT"
if [ -z "${PORTABLELM_ACCESS_TOKEN:-}" ]; then
  PORTABLELM_ACCESS_TOKEN="$(/usr/bin/python3 - <<'PYTOKEN'
import secrets
print(secrets.token_urlsafe(24))
PYTOKEN
)"
  export PORTABLELM_ACCESS_TOKEN
fi
printf '%s
' "$PORTABLELM_ACCESS_TOKEN" > "$RUNTIME_DIR/access-token"
printf 'http://localhost:3333/?access_token=%s
' "$PORTABLELM_ACCESS_TOKEN" > "$RUNTIME_DIR/url-local"
printf 'PORTABLELM_LLAMA_HOST=http://%s:%s
' "$LLAMA_HOST" "$LLAMA_PORT" > "$RUNTIME_DIR/env-summary"
chmod 600 "$RUNTIME_DIR/access-token" "$RUNTIME_DIR/url-local" "$RUNTIME_DIR/env-summary" 2>/dev/null || true

echo
echo "Starting PortableLM offline GGUF mode..."
echo "  PortableLM: http://127.0.0.1:3333/?access_token=<printed by server>"
echo "  llama.cpp:  $PORTABLELM_OLLAMA_HOST"
echo "  log:        $PORTABLELM_LOG"
echo

cd "$ROOT_DIR"
exec /usr/bin/python3 Shared/chat_server.py --llama-cpp "$@" 2>&1 | tee "$PORTABLELM_LOG"
