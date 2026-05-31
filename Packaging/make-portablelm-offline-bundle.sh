#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
NAME="PortableLM-Offline-GGUF-${STAMP}"
DIST_DIR="$ROOT_DIR/dist"
STAGE_PARENT="$DIST_DIR/stage-offline"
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
  --exclude '.openwebui-runtime/' \
  --exclude '.portable-stack-runtime/' \
  --exclude 'Shared/chat_data/' \
  --exclude 'Shared/logs/' \
  --exclude 'open-webui-data/' \
  --exclude 'portablelm.env' \
  --exclude 'openwebui.env' \
  --exclude 'dist/' \
  "$ROOT_DIR/" "$STAGE/"

# Keep this bundle scoped to PortableLM offline GGUF only. Remove the earlier
# private-host/Open WebUI packaging helpers from the staged archive.
rm -f "$STAGE/Packaging/openwebui.env.example"       "$STAGE/Packaging/start-openwebui-private.sh"       "$STAGE/Packaging/start-private-gemma-stack.sh"       "$STAGE/Packaging/README-SSD.md"       "$STAGE/Packaging/deploy-to-ssds.sh"       "$STAGE/Packaging/make-portable-bundle.sh"

# Ensure empty chat/log directories exist without carrying local tokens/logs/chats.
mkdir -p "$STAGE/Shared/chat_data" "$STAGE/Shared/logs"
chmod +x "$STAGE"/Packaging/*.sh 2>/dev/null || true

( cd "$STAGE_PARENT" && tar -czf "$ARCHIVE" "$NAME" )

printf 'bundle_dir=%s\n' "$STAGE"
printf 'archive=%s\n' "$ARCHIVE"
printf 'sha256='; shasum -a 256 "$ARCHIVE" | awk '{print $1}'
