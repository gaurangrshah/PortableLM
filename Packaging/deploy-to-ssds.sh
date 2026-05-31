#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -lt 1 ]; then
  cat >&2 <<'USAGE'
Usage:
  Packaging/deploy-to-ssds.sh /Volumes/SSD1 [/Volumes/SSD2 ...]

Copies this PortableLM tree to each target as:
  <target>/PortableLM-private-gemma

Safe behavior:
  - does not copy .git, dist, local runtime tokens, logs, or chat history
  - writes portablelm.env from the approved private template if missing
  - preserves existing portablelm.env on a target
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
  DEST="$TARGET/PortableLM-private-gemma"
  mkdir -p "$DEST"
  rsync -a --delete \
    --exclude '.git/' \
    --exclude '.pytest_cache/' \
    --exclude '__pycache__/' \
    --exclude '.portablelm-runtime/' \
    --exclude 'Shared/chat_data/' \
    --exclude 'Shared/logs/' \
    --exclude 'Shared/.ollama-runtime/' \
    --exclude 'dist/' \
    --exclude 'portablelm.env' \
    "$ROOT_DIR/" "$DEST/"
  if [ ! -f "$DEST/portablelm.env" ]; then
    cp "$ROOT_DIR/Packaging/portablelm.env.example" "$DEST/portablelm.env"
    chmod 600 "$DEST/portablelm.env" || true
  fi
  mkdir -p "$DEST/Shared/chat_data" "$DEST/Shared/logs"
  chmod +x "$DEST/Packaging/start-portablelm-private.sh" "$DEST/Packaging/deploy-to-ssds.sh" "$DEST/Packaging/make-portable-bundle.sh" 2>/dev/null || true
  echo "deployed=$DEST"
done
