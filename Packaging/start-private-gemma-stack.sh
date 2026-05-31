#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
RUNTIME_DIR="$ROOT_DIR/.portable-stack-runtime"
mkdir -p "$RUNTIME_DIR"

cleanup() {
  if [ -f "$RUNTIME_DIR/portablelm.pid" ]; then
    kill "$(cat "$RUNTIME_DIR/portablelm.pid")" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT INT TERM

echo "Starting PortableLM on 3333 and Open WebUI on 3334. Press Ctrl-C to stop both."

( cd "$ROOT_DIR" && bash Packaging/start-portablelm-private.sh ) > "$RUNTIME_DIR/portablelm.log" 2>&1 &
echo $! > "$RUNTIME_DIR/portablelm.pid"

# Give PortableLM a moment to print its tokenized URL, then show it if available.
sleep 2 || true
if [ -s "$RUNTIME_DIR/portablelm.log" ]; then
  echo
  echo "PortableLM log/token URL:"
  sed -n '1,40p' "$RUNTIME_DIR/portablelm.log"
fi

echo
exec bash "$ROOT_DIR/Packaging/start-openwebui-private.sh"
