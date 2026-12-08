#!/usr/bin/env bash
set -euo pipefail

VERSION="latest"
REPO="${CRAFT_PLANNER_REPO:-iahriZ/craft-planner}"
GITHUB_URL="${CRAFT_PLANNER_GITHUB_URL:-https://github.com}"
API_URL="${CRAFT_PLANNER_API_URL:-https://api.github.com}"
GITHUB_URL="${GITHUB_URL%/}"
API_URL="${API_URL%/}"
OUT_BIN="./bin/craft-planner-agent"
NO_AUTO_CONFIG="${CRAFT_PLANNER_NO_AUTO_CONFIG:-0}"

POSITIONAL=()
for arg in "$@"; do
  case "$arg" in
    --no-auto-config) NO_AUTO_CONFIG=1 ;;
    *) POSITIONAL+=("$arg") ;;
  esac
done
if [ "${#POSITIONAL[@]}" -ge 1 ] && [ -n "${POSITIONAL[0]}" ]; then
  VERSION="${POSITIONAL[0]}"
fi
if [ "${#POSITIONAL[@]}" -ge 2 ] && [ -n "${POSITIONAL[1]}" ]; then
  OUT_BIN="${POSITIONAL[1]}"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
SKILL_SRC="${REPO_ROOT}/skills/craft-planner-agent/SKILL.md"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH_RAW="$(uname -m)"
case "$ARCH_RAW" in
  x86_64|amd64) ARCH="amd64" ;;
  arm64|aarch64) ARCH="arm64" ;;
  *) echo "Unsupported arch: $ARCH_RAW" >&2; exit 1 ;;
esac

case "${OS}/${ARCH}" in
  darwin/arm64|darwin/amd64|linux/amd64) ;;
  *)
    echo "Unsupported platform: ${OS}/${ARCH} (supported: darwin/arm64, darwin/amd64, linux/amd64)" >&2
    exit 1
    ;;
esac

resolve_latest_tag() {
  local effective tag api_json
  effective="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "${GITHUB_URL}/${REPO}/releases/latest" 2>/dev/null || true)"
  if [[ "$effective" == *"/releases/tag/"* ]]; then
    tag="${effective##*/releases/tag/}"
    tag="${tag%%[?#]*}"
    if [ -n "$tag" ]; then
      printf '%s\n' "$tag"
      return 0
    fi
  fi
  api_json="$(curl -fsSL -H "Accept: application/vnd.github+json" -H "User-Agent: craft-planner-installer" "${API_URL}/repos/${REPO}/releases/latest")"
  if command -v python3 >/dev/null 2>&1; then
    tag="$(printf '%s' "$api_json" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tag_name",""))')"
  else
    tag="$(printf '%s' "$api_json" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  fi
  if [ -z "$tag" ]; then
    echo "Could not determine latest release tag for ${REPO}" >&2
    exit 1
  fi
  printf '%s\n' "$tag"
}

if [ "$VERSION" = "latest" ] || [ -z "$VERSION" ]; then
  TAG="$(resolve_latest_tag)"
elif [[ "$VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
  TAG="v${VERSION}"
else
  TAG="$VERSION"
fi

if [[ ! "$TAG" =~ ^v((0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*))$ ]]; then
  echo "Release tag '${TAG}' is not a SemVer release (expected vMAJOR.MINOR.PATCH, e.g. v0.39.0)." >&2
  exit 1
fi
VER="${BASH_REMATCH[1]}"

ASSET="craft-planner-agent-${VER}-${OS}-${ARCH}.tar.gz"
BASE_URL="${GITHUB_URL}/${REPO}/releases/download/${TAG}"

mkdir -p "$(dirname "$OUT_BIN")"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARCHIVE_PATH="${TMP_DIR}/${ASSET}"
EXTRACT_DIR="${TMP_DIR}/extract"
mkdir -p "$EXTRACT_DIR"

echo "[1/5] Downloading ${ASSET} (${TAG}) from ${BASE_URL}/${ASSET} ..."
curl -fL "${BASE_URL}/${ASSET}" -o "$ARCHIVE_PATH"

echo "[2/5] Verifying SHA-256 checksum and extracting archive ..."
SUMS="$(curl -fsSL "${BASE_URL}/SHA256SUMS.txt")"
EXPECTED="$(printf '%s\n' "$SUMS" | awk -v f="$ASSET" '
  $2 == f || $2 == "*"f {
    count++
    hash = tolower($1)
  }
  END {
    if (count == 1) print hash
    else if (count > 1) print "DUPLICATE"
  }
')"
if [ "$EXPECTED" = "DUPLICATE" ]; then
  echo "Duplicate checksum entry for ${ASSET} in SHA256SUMS.txt" >&2
  exit 1
fi
if [ -z "$EXPECTED" ]; then
  echo "Could not find ${ASSET} in SHA256SUMS.txt" >&2
  exit 1
fi
if command -v sha256sum >/dev/null 2>&1; then
  ACTUAL="$(sha256sum "$ARCHIVE_PATH" | awk '{print tolower($1)}')"
else
  ACTUAL="$(shasum -a 256 "$ARCHIVE_PATH" | awk '{print tolower($1)}')"
fi
if [ "$ACTUAL" != "$EXPECTED" ]; then
  echo "SHA-256 mismatch! expected=${EXPECTED} actual=${ACTUAL}" >&2
  exit 1
fi
echo "  SHA-256 OK: ${ACTUAL}"

while IFS= read -r entry; do
  [ -z "$entry" ] && continue
  case "$entry" in
    craft-planner-agent|SKILL.md) ;;
    *)
      echo "Unexpected archive entry in ${ASSET}: ${entry}" >&2
      exit 1
      ;;
  esac
done < <(tar -tzf "$ARCHIVE_PATH")

tar -xzf "$ARCHIVE_PATH" -C "$EXTRACT_DIR"
if [ ! -f "${EXTRACT_DIR}/craft-planner-agent" ]; then
  echo "Archive ${ASSET} is missing craft-planner-agent" >&2
  exit 1
fi

cp "${EXTRACT_DIR}/craft-planner-agent" "$OUT_BIN"
chmod +x "$OUT_BIN"

ABS_BIN="$(cd "$(dirname "$OUT_BIN")" && pwd)/$(basename "$OUT_BIN")"
if [ -f "${EXTRACT_DIR}/SKILL.md" ]; then
  cp "${EXTRACT_DIR}/SKILL.md" "$(dirname "$ABS_BIN")/SKILL.md"
  SKILL_SRC="$(dirname "$ABS_BIN")/SKILL.md"
fi

echo "[3/5] Running --version and --self-check ..."
"$OUT_BIN" --version
"$OUT_BIN" --self-check

CONFIGURED=()

merge_mcp_json() {
  local client_name="$1"
  local cfg_path="$2"
  local bin_path="$3"
  mkdir -p "$(dirname "$cfg_path")"
  if command -v python3 >/dev/null 2>&1; then
    if python3 - "$cfg_path" "$bin_path" <<'PY'
import json, os, shutil, sys
cfg_path, bin_path = sys.argv[1], sys.argv[2]
data = {}
if os.path.exists(cfg_path) and os.path.getsize(cfg_path) > 0:
    with open(cfg_path, "r", encoding="utf-8") as f:
        data = json.load(f)
    shutil.copy2(cfg_path, cfg_path + ".bak")
if not isinstance(data, dict):
    sys.exit(2)
servers = data.setdefault("mcpServers", {})
if not isinstance(servers, dict):
    servers = {}
    data["mcpServers"] = servers
servers["craft-planner-agent"] = {"command": bin_path, "args": ["--mcp"]}
with open(cfg_path, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False, indent=2)
    f.write("\n")
PY
    then
      echo "  [MCP] ${client_name} -> ${cfg_path}"
      CONFIGURED+=("$client_name")
    else
      echo "  [MCP] ${client_name} skipped (invalid JSON in ${cfg_path})" >&2
    fi
  else
    echo "  [MCP] python3 not found; skipping JSON merge for ${client_name}" >&2
  fi
}

if [ "$NO_AUTO_CONFIG" != "1" ]; then
  echo "[4/5] Auto-configuring detected AI clients (MCP + SKILL.md) ..."

  [ -d "${HOME}/.gemini" ] && merge_mcp_json "Antigravity" "${HOME}/.gemini/config/mcp_config.json" "$ABS_BIN"
  if [ "$OS" = "darwin" ] && [ -d "${HOME}/Library/Application Support/Claude" ]; then
    merge_mcp_json "Claude Desktop" "${HOME}/Library/Application Support/Claude/claude_desktop_config.json" "$ABS_BIN"
  elif [ -d "${HOME}/.config/Claude" ]; then
    merge_mcp_json "Claude Desktop" "${HOME}/.config/Claude/claude_desktop_config.json" "$ABS_BIN"
  fi
  [ -d "${HOME}/.claude" ] && merge_mcp_json "Claude Code" "${HOME}/.claude.json" "$ABS_BIN"
  [ -d "${HOME}/.cursor" ] && merge_mcp_json "Cursor" "${HOME}/.cursor/mcp.json" "$ABS_BIN"
  [ -d "${HOME}/.codeium/windsurf" ] && merge_mcp_json "Windsurf" "${HOME}/.codeium/windsurf/mcp_config.json" "$ABS_BIN"

  if [ -f "$SKILL_SRC" ]; then
    mkdir -p "${HOME}/.agents/skills/craft-planner-agent"
    cp "$SKILL_SRC" "${HOME}/.agents/skills/craft-planner-agent/SKILL.md"
    echo "  [Skill] Global Agents -> ${HOME}/.agents/skills/craft-planner-agent/SKILL.md"
    if [ -d "${HOME}/.gemini" ]; then
      mkdir -p "${HOME}/.gemini/skills/craft-planner-agent"
      cp "$SKILL_SRC" "${HOME}/.gemini/skills/craft-planner-agent/SKILL.md"
      echo "  [Skill] Gemini -> ${HOME}/.gemini/skills/craft-planner-agent/SKILL.md"
    fi
    if [ -d "${HOME}/.claude" ]; then
      mkdir -p "${HOME}/.claude/skills/craft-planner-agent"
      cp "$SKILL_SRC" "${HOME}/.claude/skills/craft-planner-agent/SKILL.md"
      echo "  [Skill] Claude Code -> ${HOME}/.claude/skills/craft-planner-agent/SKILL.md"
    fi
    if [ -d "${HOME}/.cursor" ]; then
      mkdir -p "${HOME}/.cursor/skills/craft-planner-agent"
      cp "$SKILL_SRC" "${HOME}/.cursor/skills/craft-planner-agent/SKILL.md"
      echo "  [Skill] Cursor -> ${HOME}/.cursor/skills/craft-planner-agent/SKILL.md"
    fi
  fi
else
  echo "[4/5] Skipped auto-configuration (--no-auto-config)."
fi

echo "[5/5] Installation complete (${TAG})!"
if [ "${#CONFIGURED[@]}" -gt 0 ]; then
  echo "  Auto-configured MCP for: ${CONFIGURED[*]}"
  echo "  Please restart/reload your AI client (or open a new chat) to activate craft-planner-agent."
else
  echo "  Add this MCP server config to your AI client:"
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
fi
echo "  Auto-update: enabled in --mcp mode (checks every 24h; manual: --check-update / --update; disable: --no-auto-update or CRAFT_PLANNER_NO_AUTO_UPDATE=1)."
echo "  Skill file: ${SKILL_SRC}"
