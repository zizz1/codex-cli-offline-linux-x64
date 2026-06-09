#!/usr/bin/env bash
set -euo pipefail

VERSION="0.138.0"
PREFIX="${HOME}/.local"

usage() {
  cat <<'EOF'
Uninstall Codex CLI files installed by this offline bundle.

Usage:
  ./uninstall.sh [--prefix DIR]

Options:
  --prefix DIR   Prefix used during installation. Default: ~/.local
  -h, --help     Show this help.
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix)
      [[ $# -ge 2 ]] || { echo "error: --prefix requires a directory" >&2; exit 2; }
      PREFIX="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

INSTALL_ROOT="${PREFIX}/lib/codex-cli-offline/${VERSION}"
BIN_DIR="${PREFIX}/bin"

rm -f -- "${BIN_DIR}/codex" "${BIN_DIR}/codex-node" "${BIN_DIR}/codex-npm"
rm -rf -- "${INSTALL_ROOT}"

echo "Removed Codex CLI offline install from ${PREFIX}"
