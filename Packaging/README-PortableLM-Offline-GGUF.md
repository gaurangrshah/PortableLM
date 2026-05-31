# PortableLM offline GGUF package

Scope: PortableLM only. No Ollama. No Open WebUI. No network model host.

This package runs PortableLM against a GGUF file stored on the SSD by starting a local llama.cpp `llama-server` on loopback and launching PortableLM in its existing `--llama-cpp` translation mode.

## Default offline model

The default manifest is:

```text
Packaging/models/portablelm-offline-model.json
```

Default selected model:

```text
Repo:     unsloth/gemma-4-E2B-it-GGUF
File:     gemma-4-E2B-it-Q4_K_M.gguf
Size:     3,106,736,256 bytes, about 2.89 GiB
SHA-256:  9378bc471710229ef165709b62e34bfb62231420ddaf6d729e727305b5b8672d
License:  Apache-2.0
Gated:    false
```

This is deliberately the small first target so we can prove the offline PortableLM path before choosing a larger 26B-class GGUF.

## One-time online preparation

From the package root while online:

```bash
bash Packaging/download-portablelm-offline-assets.sh
```

This downloads and verifies:

```text
Models/gguf/gemma-4-E2B-it-Q4_K_M.gguf
Shared/bin/llama.cpp/macos-arm64/bin/llama-server
```

The downloader verifies SHA-256 for both the model and llama.cpp macOS arm64 archive before using them.

## Offline run

After the assets are on the SSD, disconnect network if desired and run:

```bash
bash Packaging/start-portablelm-offline-gguf.sh
```

The launcher:

1. Starts SSD-local `llama-server` on `127.0.0.1:8080`.
2. Waits for the local server to answer.
3. Starts PortableLM on `127.0.0.1:3333` with `--llama-cpp`.
4. Prints the PortableLM tokenized URL.
5. Stops the child llama-server when PortableLM exits.

## Bundle just PortableLM offline

```bash
bash Packaging/make-portablelm-offline-bundle.sh
```

The bundle includes downloaded model/engine assets if present, but excludes runtime logs/tokens/chats.

## Larger candidate after the offline path works

Closest-to-current larger candidate:

```text
Repo: unsloth/gemma-4-26B-A4B-it-GGUF
File: gemma-4-26B-A4B-it-UD-Q3_K_M.gguf
Size: about 11.85 GiB
```

Do not switch to this until the small offline package is proven end-to-end.
