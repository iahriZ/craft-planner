#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-v37}"
REPO="${CRAFT_PLANNER_REPO:-iahriZ/craft-planner}"
OUT_BIN="${2:-./bin/craft-planner-agent}"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH_RAW="$(uname -m)"
case "$ARCH_RAW" in
  x86_64|amd64) ARCH="amd64" ;;
  arm64|aarch64) ARCH="arm64" ;;
  *) echo "Unsupported arch: $ARCH_RAW" >&2; exit 1 ;;
esac

ASSET="craft-planner-agent-${VERSION}-${OS}-${ARCH}"
BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"

mkdir -p "$(dirname "$OUT_BIN")"
echo "[1/4] Downloading ${ASSET} from ${BASE_URL}/${ASSET} ..."
curl -fL "${BASE_URL}/${ASSET}" -o "$OUT_BIN"
chmod +x "$OUT_BIN"

echo "[2/4] Verifying SHA-256 checksum ..."
SUMS="$(curl -fsSL "${BASE_URL}/SHA256SUMS.txt")"
EXPECTED="$(printf '%s\n' "$SUMS" | awk -v f="$ASSET" '$2 == f || $2 == "*"f {print tolower($1); exit}')"
if [ -z "$EXPECTED" ]; then
  echo "Could not find ${ASSET} in SHA256SUMS.txt" >&2
  exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL="$(sha256sum "$OUT_BIN" | awk '{print tolower($1)}')"
else
  ACTUAL="$(shasum -a 256 "$OUT_BIN" | awk '{print tolower($1)}')"
fi
if [ "$ACTUAL" != "$EXPECTED" ]; then
  rm -f "$OUT_BIN"
  echo "SHA-256 mismatch! expected=${EXPECTED} actual=${ACTUAL}" >&2
  exit 1
fi
echo "  SHA-256 OK: ${ACTUAL}"

echo "[3/4] Running --self-check ..."
"$OUT_BIN" --self-check

ABS_BIN="$(cd "$(dirname "$OUT_BIN")" && pwd)/$(basename "$OUT_BIN")"
echo "[4/4] Ready! Add this MCP server config to your AI client:"
cat <<EOF
{
  "mcpServers": {
    "craft-planner-agent": {
      "command": "$ABS_BIN",
      "args": ["--mcp"]
    }
  }
}
EOF
echo "Skill file: $(pwd)/skills/craft-planner-agent/SKILL.md"
