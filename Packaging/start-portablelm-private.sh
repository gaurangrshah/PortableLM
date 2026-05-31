#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SHARED_DIR="$ROOT_DIR/Shared"
ENV_FILE="$ROOT_DIR/portablelm.env"

if [ -f "$ENV_FILE" ]; then
  # shellcheck disable=SC1090
  set -a
  . "$ENV_FILE"
  set +a
fi

: "${PORTABLELM_OLLAMA_HOST:=http://hp-inf:11434}"
export PORTABLELM_OLLAMA_HOST

if command -v python3 >/dev/null 2>&1; then
  PY=python3
elif command -v python >/dev/null 2>&1; then
  PY=python
else
  echo "ERROR: Python not found. Install Python 3 on this machine." >&2
  exit 1
fi

printf '\nPortableLM private launch\n'
printf '  Root: %s\n' "$ROOT_DIR"
printf '  Model host: %s\n' "$PORTABLELM_OLLAMA_HOST"
printf '  Bind: localhost by default; pass --lan only on a trusted network.\n\n'
exec "$PY" "$SHARED_DIR/chat_server.py" "$@"
