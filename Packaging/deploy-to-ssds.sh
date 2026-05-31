#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  cat >&2 <<'USAGE'
Usage:
  Packaging/deploy-to-ssds.sh /Volumes/SSD1 [/Volumes/SSD2 ...]

Copies this PortableLM tree to each target as:
  <target>/PrivateGemma-PortableLM-OpenWebUI

Safe behavior:
  - does not copy .git, dist, local runtime tokens, logs, chat history, or Open WebUI data
  - writes portablelm.env/openwebui.env from approved private templates if missing
  - preserves existing per-SSD env files and Open WebUI data
USAGE
  exit 2
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

for TARGET in "$@"; do
  if [ ! -d "$TARGET" ]; then
    echo "ERROR: target does not exist or is not a directory: $TARGET" >&2
    exit 1
  fi
  DEST="$TARGET/PrivateGemma-PortableLM-OpenWebUI"
  mkdir -p "$DEST"
  rsync -a --delete \
    --exclude '.git' \
    --exclude '.git/' \
    --exclude '.pytest_cache/' \
    --exclude '__pycache__/' \
    --exclude '.portablelm-runtime/' \
    --exclude 'Shared/chat_data/' \
    --exclude 'Shared/logs/' \
    --exclude 'Shared/.ollama-runtime/' \
    --exclude 'dist/' \
    --exclude 'portablelm.env' \
    --exclude 'openwebui.env' \
    --exclude '.openwebui-runtime/' \
    --exclude '.portable-stack-runtime/' \
    --exclude 'open-webui-data/' \
    "$ROOT_DIR/" "$DEST/"
  if [ ! -f "$DEST/portablelm.env" ]; then
    cp "$ROOT_DIR/Packaging/portablelm.env.example" "$DEST/portablelm.env"
    chmod 600 "$DEST/portablelm.env" || true
  fi
  if [ ! -f "$DEST/openwebui.env" ]; then
    cp "$ROOT_DIR/Packaging/openwebui.env.example" "$DEST/openwebui.env"
    chmod 600 "$DEST/openwebui.env" || true
  fi
  mkdir -p "$DEST/Shared/chat_data" "$DEST/Shared/logs" "$DEST/open-webui-data"
  chmod +x "$DEST"/Packaging/*.sh 2>/dev/null || true
  echo "deployed=$DEST"
done
