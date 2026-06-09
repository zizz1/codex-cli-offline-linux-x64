#!/usr/bin/env bash
set -euo pipefail

OWNER="${GITHUB_OWNER:-zizz1}"
REPO="${GITHUB_REPO:-codex-cli-offline-linux-x64}"
DESCRIPTION="${GITHUB_REPO_DESCRIPTION:-Codex CLI 0.138.0 offline installer for Linux x86_64}"
PRIVATE="${GITHUB_PRIVATE:-false}"
TAG="${GITHUB_RELEASE_TAG:-v0.138.0-linux-x64-offline}"
ASSET="${GITHUB_RELEASE_ASSET:-release-assets/codex-cli-0.138.0-linux-x64-offline.tar.gz}"

if [[ -z "${GITHUB_TOKEN:-}" ]]; then
  cat >&2 <<'EOF'
error: GITHUB_TOKEN is not set.

Create a GitHub fine-grained token with repository Contents write access, then run:

  export GITHUB_TOKEN='ghp_or_github_pat_...'
  ./publish_to_github.sh
EOF
  exit 2
fi

if [[ ! -f "${ASSET}" ]]; then
  echo "error: release asset not found: ${ASSET}" >&2
  exit 1
fi

api() {
  local method="$1"
  local url="$2"
  local data="${3:-}"
  if [[ -n "${data}" ]]; then
    curl -fsS -X "${method}" \
      -H "Accept: application/vnd.github+json" \
      -H "Authorization: Bearer ${GITHUB_TOKEN}" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      -d "${data}" \
      "${url}"
  else
    curl -fsS -X "${method}" \
      -H "Accept: application/vnd.github+json" \
      -H "Authorization: Bearer ${GITHUB_TOKEN}" \
      -H "X-GitHub-Api-Version: 2022-11-28" \
      "${url}"
  fi
}

repo_url="https://api.github.com/repos/${OWNER}/${REPO}"
if api GET "${repo_url}" >/tmp/codex_repo_check.json 2>/tmp/codex_repo_check.err; then
  echo "Repository already exists: ${OWNER}/${REPO}"
else
  if grep -q "404" /tmp/codex_repo_check.err 2>/dev/null; then
    echo "Creating repository: ${OWNER}/${REPO}"
    api POST "https://api.github.com/user/repos" \
      "{\"name\":\"${REPO}\",\"description\":\"${DESCRIPTION}\",\"private\":${PRIVATE},\"has_issues\":true,\"has_projects\":false,\"has_wiki\":false}" \
      >/tmp/codex_repo_create.json
  else
    cat /tmp/codex_repo_check.err >&2
    exit 1
  fi
fi
rm -f /tmp/codex_repo_check.json /tmp/codex_repo_check.err /tmp/codex_repo_create.json

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "git@github.com:${OWNER}/${REPO}.git"
else
  git remote add origin "git@github.com:${OWNER}/${REPO}.git"
fi

git push -u origin main

release_json="/tmp/codex_release.json"
if api GET "https://api.github.com/repos/${OWNER}/${REPO}/releases/tags/${TAG}" >"${release_json}" 2>/tmp/codex_release_check.err; then
  echo "Release already exists: ${TAG}"
else
  if grep -q "404" /tmp/codex_release_check.err 2>/dev/null; then
    echo "Creating release: ${TAG}"
    api POST "https://api.github.com/repos/${OWNER}/${REPO}/releases" \
      "{\"tag_name\":\"${TAG}\",\"name\":\"Codex CLI 0.138.0 Linux x86_64 offline bundle\",\"body\":\"Offline installer archive is attached below. SHA256: bc3e2c388ab059a67833faddbcda839bc6ea55c43054287008edbc1698be98a9\",\"draft\":false,\"prerelease\":false}" \
      >"${release_json}"
  else
    cat /tmp/codex_release_check.err >&2
    exit 1
  fi
fi
rm -f /tmp/codex_release_check.err

upload_url="$(python3 - <<'PY' "${release_json}"
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    data = json.load(f)
print(data["upload_url"].split("{", 1)[0])
PY
)"

asset_name="$(basename "${ASSET}")"
echo "Uploading release asset: ${asset_name}"
curl -fsS \
  -H "Accept: application/vnd.github+json" \
  -H "Authorization: Bearer ${GITHUB_TOKEN}" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  -H "Content-Type: application/gzip" \
  --data-binary @"${ASSET}" \
  "${upload_url}?name=${asset_name}" \
  >/tmp/codex_asset_upload.json

rm -f "${release_json}" /tmp/codex_asset_upload.json
echo "Published: https://github.com/${OWNER}/${REPO}"
echo "Release: https://github.com/${OWNER}/${REPO}/releases/tag/${TAG}"
