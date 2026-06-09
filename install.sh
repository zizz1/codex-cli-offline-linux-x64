#!/usr/bin/env bash
set -euo pipefail

VERSION="0.138.0"
TARGET_OS="linux"
TARGET_ARCH="x86_64"
DEFAULT_PREFIX="${HOME}/.local"

usage() {
  cat <<'EOF'
Install Codex CLI from this offline bundle.

Usage:
  ./install.sh [--prefix DIR] [--native-only] [--force] [--no-path-hint]

Options:
  --prefix DIR     Install under DIR. Default: ~/.local
  --native-only    Install only the self-contained native Codex binary payload.
  --force          Replace an existing Codex offline install under the prefix.
  --no-path-hint   Do not print shell PATH instructions.
  -h, --help       Show this help.

Examples:
  ./install.sh
  ./install.sh --prefix /opt/codex-cli --force
EOF
}

PREFIX="${DEFAULT_PREFIX}"
NATIVE_ONLY=0
FORCE=0
PATH_HINT=1

while [[ $# -gt 0 ]]; do
  case "$1" in
    --prefix)
      [[ $# -ge 2 ]] || { echo "error: --prefix requires a directory" >&2; exit 2; }
      PREFIX="$2"
      shift 2
      ;;
    --native-only)
      NATIVE_ONLY=1
      shift
      ;;
    --force)
      FORCE=1
      shift
      ;;
    --no-path-hint)
      PATH_HINT=0
      shift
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

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
PAYLOAD_DIR="${SCRIPT_DIR}/payload"
NATIVE_SRC="${PAYLOAD_DIR}/native"
NODE_SRC="${PAYLOAD_DIR}/node"
NPM_GLOBAL_SRC="${PAYLOAD_DIR}/npm-global"

if [[ ! -x "${NATIVE_SRC}/bin/codex" ]]; then
  echo "error: missing payload/native/bin/codex" >&2
  exit 1
fi

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "error: this bundle targets Linux ${TARGET_ARCH}; detected $(uname -s)" >&2
  exit 1
fi

MACHINE="$(uname -m)"
if [[ "${MACHINE}" != "${TARGET_ARCH}" && "${MACHINE}" != "amd64" ]]; then
  echo "error: this bundle targets ${TARGET_ARCH}; detected ${MACHINE}" >&2
  exit 1
fi

INSTALL_ROOT="${PREFIX}/lib/codex-cli-offline/${VERSION}"
BIN_DIR="${PREFIX}/bin"

if [[ -e "${INSTALL_ROOT}" ]]; then
  if [[ "${FORCE}" -ne 1 ]]; then
    echo "error: ${INSTALL_ROOT} already exists. Re-run with --force to replace it." >&2
    exit 1
  fi
  rm -rf -- "${INSTALL_ROOT}"
fi

mkdir -p -- "${INSTALL_ROOT}" "${BIN_DIR}"
cp -a -- "${NATIVE_SRC}" "${INSTALL_ROOT}/native"

if [[ "${NATIVE_ONLY}" -ne 1 ]]; then
  cp -a -- "${NODE_SRC}" "${INSTALL_ROOT}/node"
  cp -a -- "${NPM_GLOBAL_SRC}" "${INSTALL_ROOT}/npm-global"
fi

cat > "${BIN_DIR}/codex" <<EOF
#!/usr/bin/env bash
exec "${INSTALL_ROOT}/native/bin/codex" "\$@"
EOF
chmod 0755 "${BIN_DIR}/codex"

if [[ "${NATIVE_ONLY}" -ne 1 ]]; then
  cat > "${BIN_DIR}/codex-node" <<EOF
#!/usr/bin/env bash
export PATH="${INSTALL_ROOT}/node/bin:\${PATH}"
exec "${INSTALL_ROOT}/node/bin/node" "${INSTALL_ROOT}/npm-global/lib/node_modules/@openai/codex/bin/codex.js" "\$@"
EOF
  chmod 0755 "${BIN_DIR}/codex-node"

  cat > "${BIN_DIR}/codex-npm" <<EOF
#!/usr/bin/env bash
export PATH="${INSTALL_ROOT}/node/bin:\${PATH}"
exec "${INSTALL_ROOT}/node/bin/node" "${INSTALL_ROOT}/node/lib/node_modules/npm/bin/npm-cli.js" "\$@"
EOF
  chmod 0755 "${BIN_DIR}/codex-npm"
fi

"${BIN_DIR}/codex" --version >/tmp/codex-offline-install-version.txt
INSTALLED_VERSION="$(cat /tmp/codex-offline-install-version.txt)"
rm -f /tmp/codex-offline-install-version.txt

echo "Installed ${INSTALLED_VERSION}"
echo "Command: ${BIN_DIR}/codex"
if [[ "${NATIVE_ONLY}" -ne 1 ]]; then
  echo "Node fallback: ${BIN_DIR}/codex-node"
  echo "Bundled npm: ${BIN_DIR}/codex-npm"
fi

if [[ "${PATH_HINT}" -eq 1 ]]; then
  case ":${PATH}:" in
    *":${BIN_DIR}:"*) ;;
    *)
      echo
      echo "Add this to your shell profile if codex is not on PATH:"
      echo "  export PATH=\"${BIN_DIR}:\$PATH\""
      ;;
  esac
fi
