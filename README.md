# Codex CLI Offline Bundle

This bundle installs Codex CLI without using the network.

- Codex CLI version: `0.138.0`
- Target platform: Linux `x86_64`
- Primary runtime: statically linked native Codex binary
- Included compatibility runtime: Node `v22.22.2`, npm `10.9.7`, and the npm `@openai/codex` package tree

## Install

Download the `.tar.gz` file from this repository's GitHub Release page, then
copy it to the offline Linux machine. On the offline machine, run:

```bash
tar -xzf codex-cli-0.138.0-linux-x64-offline.tar.gz
cd codex-cli-0.138.0-linux-x64-offline
./install.sh
```

The default install prefix is `~/.local`. To install somewhere else:

```bash
./install.sh --prefix /opt/codex-cli --force
```

The installed commands are:

- `codex`: main command, runs the bundled native Codex binary
- `codex-node`: fallback command, runs the npm entrypoint with bundled Node
- `codex-npm`: bundled npm, included for inspection or local package operations

If `codex` is not found after installation, add the install prefix bin directory
to your shell profile:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

## Verify

```bash
codex --version
codex --help
```

Expected version:

```text
codex-cli 0.138.0
```

## Auth And Offline Use

This bundle covers installation and local runtime dependencies. Codex CLI still
needs either:

- network access to use OpenAI hosted models after login or API-key setup, or
- a configured local/open-source provider for offline model execution.

For a fully air-gapped computer, install succeeds and local commands such as
`codex --version`, `codex --help`, and local configuration work, but calls to
OpenAI-hosted models will not work without network access.

## Uninstall

From this directory:

```bash
./uninstall.sh
```

If you installed with a custom prefix:

```bash
./uninstall.sh --prefix /opt/codex-cli
```

## Contents

- `payload/native`: statically linked Codex binary and bundled helper binaries
- `payload/node`: Node/npm/corepack runtime copied from the build machine
- `payload/npm-global`: npm package tree for `@openai/codex`
- `install.sh`: offline installer
- `uninstall.sh`: cleanup script
