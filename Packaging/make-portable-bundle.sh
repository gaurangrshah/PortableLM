#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
NAME="PortableLM-private-gemma-${STAMP}"
DIST_DIR="$ROOT_DIR/dist"
STAGE_PARENT="$DIST_DIR/stage"
STAGE="$STAGE_PARENT/$NAME"
ARCHIVE="$DIST_DIR/$NAME.tar.gz"

rm -rf "$STAGE_PARENT"
mkdir -p "$STAGE_PARENT" "$DIST_DIR"

rsync -a \
  --exclude '.git/' \
  --exclude '.pytest_cache/' \
  --exclude '__pycache__/' \
  --exclude '.portablelm-runtime/' \
  --exclude 'Shared/chat_data/' \
  --exclude 'Shared/logs/' \
  --exclude 'Shared/.ollama-runtime/' \
  --exclude 'dist/' \
  "$ROOT_DIR/" "$STAGE/"

cp "$ROOT_DIR/Packaging/portablelm.env.example" "$STAGE/portablelm.env"
chmod 600 "$STAGE/portablelm.env" || true
chmod +x "$STAGE/Packaging/start-portablelm-private.sh" "$STAGE/Packaging/deploy-to-ssds.sh" "$STAGE/Packaging/make-portable-bundle.sh" 2>/dev/null || true

# Ensure runtime dirs exist but contain no local chat/log/token state.
mkdir -p "$STAGE/Shared/chat_data" "$STAGE/Shared/logs"

( cd "$STAGE_PARENT" && tar -czf "$ARCHIVE" "$NAME" )

printf 'bundle_dir=%s\n' "$STAGE"
printf 'archive=%s\n' "$ARCHIVE"
printf 'sha256='; shasum -a 256 "$ARCHIVE" | awk '{print $1}'
