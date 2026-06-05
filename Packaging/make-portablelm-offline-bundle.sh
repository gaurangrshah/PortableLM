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

# Make the bundle truly portable: the local Shared/bin/.../bin/llama-server is a
# convenience shim that may point at an absolute off-drive path (the dev tree).
# rsync -a preserves it verbatim, which breaks the bundle on any other Mac.
# Repoint it to a RELATIVE link to the real binary that lives alongside in
# llama-b9442/, and fail loudly if that real binary did not make it into the stage.
LLAMA_BIN_DIR="$STAGE/Shared/bin/llama.cpp/macos-arm64/bin"
LLAMA_REAL="$STAGE/Shared/bin/llama.cpp/macos-arm64/llama-b9442/llama-server"
if [ -e "$LLAMA_BIN_DIR/llama-server" ] || [ -L "$LLAMA_BIN_DIR/llama-server" ]; then
  if [ ! -f "$LLAMA_REAL" ]; then
    echo "ERROR: bundled llama-server binary missing at $LLAMA_REAL" >&2
    echo "Run Packaging/download-portablelm-offline-assets.sh first." >&2
    exit 1
  fi
  ( cd "$LLAMA_BIN_DIR" && ln -sf ../llama-b9442/llama-server llama-server )
  echo "Repointed bundle llama-server shim -> ../llama-b9442/llama-server (relative, on-drive)"
fi

# Ensure empty chat/log directories exist without carrying local tokens/logs/chats.
mkdir -p "$STAGE/Shared/chat_data" "$STAGE/Shared/logs"
chmod +x "$STAGE"/Packaging/*.sh 2>/dev/null || true

( cd "$STAGE_PARENT" && tar -czf "$ARCHIVE" "$NAME" )

printf 'bundle_dir=%s\n' "$STAGE"
printf 'archive=%s\n' "$ARCHIVE"
printf 'sha256='; shasum -a 256 "$ARCHIVE" | awk '{print $1}'
