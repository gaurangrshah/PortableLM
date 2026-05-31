#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$ROOT_DIR/openwebui.env"
RUNTIME_DIR="$ROOT_DIR/.openwebui-runtime"
DATA_DIR="$ROOT_DIR/open-webui-data"

if [ -f "$ENV_FILE" ]; then
  # shellcheck disable=SC1090
  set -a
  . "$ENV_FILE"
  set +a
fi

: "${OPENWEBUI_OLLAMA_BASE_URL:=http://hp-inf:11434}"
: "${OPENWEBUI_DEFAULT_MODELS:=gemma4:26b}"
: "${OPENWEBUI_PORT:=3334}"
: "${OPENWEBUI_WEBUI_AUTH:=true}"
: "${OPENWEBUI_IMAGE:=ghcr.io/open-webui/open-webui:main}"
: "${OPENWEBUI_CONTAINER_NAME:=portable-open-webui-gemma}"

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is required to run Open WebUI from this portable package." >&2
  echo "       Install/start Docker Desktop or run on a host with Docker Engine." >&2
  exit 1
fi

mkdir -p "$RUNTIME_DIR" "$DATA_DIR"
chmod 700 "$RUNTIME_DIR" 2>/dev/null || true

SECRET_FILE="$RUNTIME_DIR/webui-secret-key"
if [ ! -f "$SECRET_FILE" ]; then
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex 32 > "$SECRET_FILE"
  else
    python3 - <<'PY' > "$SECRET_FILE"
import secrets
print(secrets.token_hex(32))
PY
  fi
  chmod 600 "$SECRET_FILE" 2>/dev/null || true
fi
WEBUI_SECRET_KEY_VALUE="$(tr -d '\r\n' < "$SECRET_FILE")"

if ! curl -fsS --max-time 5 "$OPENWEBUI_OLLAMA_BASE_URL/api/tags" >/dev/null 2>&1; then
  cat >&2 <<MSG
WARNING: Could not reach Ollama at $OPENWEBUI_OLLAMA_BASE_URL/api/tags from the host.
Open WebUI will still start, but model listing/chat may fail until this URL is reachable.
If this is a MagicDNS issue, set OPENWEBUI_OLLAMA_BASE_URL to hp-inf's Tailscale IP in:
  $ENV_FILE
MSG
fi

# Replace only this package-owned container name. Persistent user/chat data remains
# in $DATA_DIR unless the operator deletes it.
docker rm -f "$OPENWEBUI_CONTAINER_NAME" >/dev/null 2>&1 || true

echo
echo "Open WebUI private launch"
echo "  Root: $ROOT_DIR"
echo "  UI: http://127.0.0.1:$OPENWEBUI_PORT"
echo "  Model host: $OPENWEBUI_OLLAMA_BASE_URL"
echo "  Default model: $OPENWEBUI_DEFAULT_MODELS"
echo "  Data dir: $DATA_DIR"
echo

exec docker run --rm \
  --name "$OPENWEBUI_CONTAINER_NAME" \
  -p "127.0.0.1:${OPENWEBUI_PORT}:8080" \
  -v "$DATA_DIR:/app/backend/data" \
  -e DO_NOT_TRACK=true \
  -e SCARF_NO_ANALYTICS=true \
  -e ANONYMIZED_TELEMETRY=false \
  -e ENABLE_OPENAI_API=false \
  -e OLLAMA_BASE_URL="$OPENWEBUI_OLLAMA_BASE_URL" \
  -e DEFAULT_MODELS="$OPENWEBUI_DEFAULT_MODELS" \
  -e WEBUI_AUTH="$OPENWEBUI_WEBUI_AUTH" \
  -e WEBUI_SECRET_KEY="$WEBUI_SECRET_KEY_VALUE" \
  "$OPENWEBUI_IMAGE"
