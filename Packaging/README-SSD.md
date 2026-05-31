# PortableLM private SSD package

This package is the local/private PortableLM variant wired for the approved hp-inf Ollama model source.

## Security posture

- PortableLM binds to localhost by default.
- API/proxy endpoints require the per-run PortableLM access token.
- Model source is private Ollama on the tailnet: `http://hp-inf:11434`.
- The model currently expected from hp-inf is `gemma4:26b`.
- Do not repoint `PORTABLELM_OLLAMA_HOST` to public/cloud endpoints for this workspace.
- When using an external Ollama host, PortableLM will not start/stop that external engine from the UI.

## Run from an SSD

From the copied folder:

```bash
cd /Volumes/<SSD>/PortableLM-private-gemma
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

## Copy to one or more SSDs

From the source worktree or an existing copy:

```bash
bash Packaging/deploy-to-ssds.sh /Volumes/SSD1 /Volumes/SSD2
```

Each target receives:

```text
<SSD>/PortableLM-private-gemma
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
```

Default:

```bash
PORTABLELM_OLLAMA_HOST=http://hp-inf:11434
```

Leave `PORTABLELM_ACCESS_TOKEN` unset unless you need a fixed automation token; unset gives a fresh per-run token.

## Smoke test

After launching, verify:

```bash
curl -i http://127.0.0.1:3333/ollama/api/tags
```

Expected without token: `403`.

Then open the printed tokenized URL in the browser and confirm the model dropdown shows `gemma4:26b`.
