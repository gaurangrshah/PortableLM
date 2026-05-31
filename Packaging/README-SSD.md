# Private Gemma SSD package: PortableLM + Open WebUI

This package contains the local/private PortableLM variant plus an Open WebUI launcher. Both are wired to the approved hp-inf Ollama model source and default to `gemma4:26b`.

## Security posture

- PortableLM binds to localhost by default.
- Open WebUI binds to localhost on a separate port by default.
- API/proxy endpoints require the per-run PortableLM access token.
- Model source is private Ollama on the tailnet: `http://hp-inf:11434`.
- The model currently expected from hp-inf is `gemma4:26b`.
- Do not repoint `PORTABLELM_OLLAMA_HOST` to public/cloud endpoints for this workspace.
- When using an external Ollama host, PortableLM will not start/stop that external engine from the UI.

## Run from an SSD

### PortableLM

From the copied folder:

```bash
cd /Volumes/<SSD>/PrivateGemma-PortableLM-OpenWebUI
bash Packaging/start-portablelm-private.sh
```

The server prints a URL like:

```text
http://localhost:3333/?access_token=...
```

Use the exact printed URL. Do not use bare `http://localhost:3333` for API-backed UI use.

For trusted LAN/mobile testing only:

```bash
bash Packaging/start-portablelm-private.sh --lan
```


### Open WebUI side-by-side

Requires Docker Desktop or Docker Engine on the machine running the SSD copy.

```bash
cd /Volumes/<SSD>/PrivateGemma-PortableLM-OpenWebUI
bash Packaging/start-openwebui-private.sh
```

Open WebUI listens on:

```text
http://127.0.0.1:3334
```

It uses:

```bash
OPENWEBUI_OLLAMA_BASE_URL=http://hp-inf:11434
OPENWEBUI_DEFAULT_MODELS=gemma4:26b
```

The first browser visit creates the local Open WebUI admin account in that SSD copy's `open-webui-data/` directory. That directory is runtime/user data and is excluded from bundles and cross-SSD deploy copies.

If Docker on a device cannot resolve `hp-inf`, edit `openwebui.env` on that SSD and set `OPENWEBUI_OLLAMA_BASE_URL` to hp-inf's Tailscale IP.

### Start both local UIs

```bash
cd /Volumes/<SSD>/PrivateGemma-PortableLM-OpenWebUI
bash Packaging/start-private-gemma-stack.sh
```

This starts PortableLM on `http://127.0.0.1:3333` and Open WebUI on `http://127.0.0.1:3334`.

## Copy to one or more SSDs

From the source worktree or an existing copy:

```bash
bash Packaging/deploy-to-ssds.sh /Volumes/SSD1 /Volumes/SSD2
```

Each target receives:

```text
<SSD>/PrivateGemma-PortableLM-OpenWebUI
```

The deploy script excludes local runtime files, `.git`, chat history, logs, and packaging output.

## Make a tarball bundle

```bash
bash Packaging/make-portable-bundle.sh
```

Output is written under `dist/` with a SHA-256 checksum.

## Per-SSD config

Each SSD has a local file:

```text
portablelm.env
openwebui.env
```

PortableLM default:

```bash
PORTABLELM_OLLAMA_HOST=http://hp-inf:11434
```

Leave `PORTABLELM_ACCESS_TOKEN` unset unless you need a fixed automation token; unset gives a fresh per-run token.

Open WebUI defaults:

```bash
OPENWEBUI_OLLAMA_BASE_URL=http://hp-inf:11434
OPENWEBUI_DEFAULT_MODELS=gemma4:26b
OPENWEBUI_PORT=3334
OPENWEBUI_WEBUI_AUTH=true
```

## Smoke test

After launching, verify:

```bash
curl -i http://127.0.0.1:3333/ollama/api/tags
```

Expected without token: `403`.

Then open the printed tokenized URL in the browser and confirm the model dropdown shows `gemma4:26b`.

For Open WebUI, launch it and open `http://127.0.0.1:3334`; confirm the model selector shows `gemma4:26b`.
