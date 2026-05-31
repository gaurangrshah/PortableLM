#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
NAME="PrivateGemma-PortableLM-OpenWebUI-${STAMP}"
DIST_DIR="$ROOT_DIR/dist"
STAGE_PARENT="$DIST_DIR/stage"
STAGE="$STAGE_PARENT/$NAME"
ARCHIVE="$DIST_DIR/$NAME.tar.gz"

rm -rf "$STAGE_PARENT"
mkdir -p "$STAGE_PARENT" "$DIST_DIR"

rsync -a \
  --exclude '.git' \
  --exclude '.git/' \
  --exclude '.pytest_cache/' \
  --exclude '__pycache__/' \
  --exclude '.portablelm-runtime/' \
  --exclude 'Shared/chat_data/' \
  --exclude 'Shared/logs/' \
  --exclude 'Shared/.ollama-runtime/' \
  --exclude '.openwebui-runtime/' \
  --exclude '.portable-stack-runtime/' \
  --exclude 'open-webui-data/' \
  --exclude 'openwebui.env' \
  --exclude 'dist/' \
  "$ROOT_DIR/" "$STAGE/"

cp "$ROOT_DIR/Packaging/portablelm.env.example" "$STAGE/portablelm.env"
cp "$ROOT_DIR/Packaging/openwebui.env.example" "$STAGE/openwebui.env"
chmod 600 "$STAGE/portablelm.env" "$STAGE/openwebui.env" || true
chmod +x "$STAGE"/Packaging/*.sh 2>/dev/null || true

# Ensure runtime dirs exist but contain no local chat/log/token/account state.
mkdir -p "$STAGE/Shared/chat_data" "$STAGE/Shared/logs" "$STAGE/open-webui-data"

( cd "$STAGE_PARENT" && tar -czf "$ARCHIVE" "$NAME" )

printf 'bundle_dir=%s\n' "$STAGE"
printf 'archive=%s\n' "$ARCHIVE"
printf 'sha256='; shasum -a 256 "$ARCHIVE" | awk '{print $1}'
