#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
MANIFEST="${PORTABLELM_OFFLINE_MANIFEST:-$SCRIPT_DIR/models/portablelm-offline-model.json}"

if [ ! -f "$MANIFEST" ]; then
  echo "ERROR: missing manifest: $MANIFEST" >&2
  exit 1
fi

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

MODEL_URL="$(json_get url)"
MODEL_FILE="$(json_get filename)"
MODEL_SHA="$(json_get sha256)"
MODEL_SIZE="$(json_get size_bytes)"
LLAMA_URL="$(json_get llama_cpp.macos_arm64_url)"
LLAMA_ASSET="$(json_get llama_cpp.macos_arm64_asset)"
LLAMA_SHA="$(json_get llama_cpp.macos_arm64_sha256)"

MODEL_DIR="$ROOT_DIR/Models/gguf"
LLAMA_ROOT="$ROOT_DIR/Shared/bin/llama.cpp"
DOWNLOAD_DIR="$LLAMA_ROOT/downloads"
LLAMA_ARCHIVE="$DOWNLOAD_DIR/$LLAMA_ASSET"
LLAMA_INSTALL="$LLAMA_ROOT/macos-arm64"
MODEL_PATH="$MODEL_DIR/$MODEL_FILE"

mkdir -p "$MODEL_DIR" "$DOWNLOAD_DIR" "$LLAMA_INSTALL"

sha256_file() {
  shasum -a 256 "$1" | awk '{print $1}'
}

verify_sha() {
  local file="$1" expected="$2" actual
  actual="$(sha256_file "$file")"
  if [ "$actual" != "$expected" ]; then
    echo "ERROR: SHA-256 mismatch for $file" >&2
    echo "expected=$expected" >&2
    echo "actual=$actual" >&2
    exit 1
  fi
}

download_if_needed() {
  local url="$1" path="$2" expected_sha="$3"
  if [ -f "$path" ]; then
    if [ "$(sha256_file "$path")" = "$expected_sha" ]; then
      echo "already_verified=$path"
      return
    fi
    echo "WARNING: existing file failed SHA check; resuming/replacing: $path" >&2
  fi
  echo "downloading=$url"
  curl -L --fail --continue-at - --output "$path" "$url"
  verify_sha "$path" "$expected_sha"
}

download_if_needed "$MODEL_URL" "$MODEL_PATH" "$MODEL_SHA"
actual_size="$(wc -c < "$MODEL_PATH" | tr -d ' ')"
if [ "$actual_size" != "$MODEL_SIZE" ]; then
  echo "ERROR: model size mismatch for $MODEL_PATH" >&2
  echo "expected=$MODEL_SIZE actual=$actual_size" >&2
  exit 1
fi

download_if_needed "$LLAMA_URL" "$LLAMA_ARCHIVE" "$LLAMA_SHA"

echo "extracting_llama_cpp=$LLAMA_INSTALL"
rm -rf "$LLAMA_INSTALL.tmp"
mkdir -p "$LLAMA_INSTALL.tmp"
tar -xzf "$LLAMA_ARCHIVE" -C "$LLAMA_INSTALL.tmp"
# llama.cpp release archives currently contain bin/ directly. Preserve whatever
# top-level layout they ship, but expose a stable macos-arm64/bin path.
rm -rf "$LLAMA_INSTALL"
mv "$LLAMA_INSTALL.tmp" "$LLAMA_INSTALL"

if [ ! -x "$LLAMA_INSTALL/bin/llama-server" ]; then
  found="$(find "$LLAMA_INSTALL" -type f -name llama-server -perm +111 2>/dev/null | head -1 || true)"
  if [ -n "$found" ]; then
    mkdir -p "$LLAMA_INSTALL/bin"
    ln -sf "$found" "$LLAMA_INSTALL/bin/llama-server"
  fi
fi

if [ ! -x "$LLAMA_INSTALL/bin/llama-server" ]; then
  echo "ERROR: llama-server not found after extracting $LLAMA_ARCHIVE" >&2
  find "$LLAMA_INSTALL" -maxdepth 3 -type f | sed -n '1,80p' >&2
  exit 1
fi

cat <<DONE
model=$MODEL_PATH
model_sha256=$MODEL_SHA
llama_server=$LLAMA_INSTALL/bin/llama-server
llama_archive_sha256=$LLAMA_SHA
status=offline_assets_ready
DONE
