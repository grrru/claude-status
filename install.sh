#!/usr/bin/env bash
set -o errexit -o nounset -o pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$HOME/.local/bin"

target="claude"
target_set=0
open_config=1
while [ $# -gt 0 ]; do
  case "$1" in
  --no-config) open_config=0; shift ;;
  claude|agy)
    if [ "$target_set" = "1" ]; then
      echo "Usage: $0 [claude|agy] [--no-config]" >&2
      exit 1
    fi
    target="$1"
    target_set=1
    shift
    ;;
  -h|--help)
    echo "Usage: $0 [claude|agy] [--no-config]"
    exit 0
    ;;
  *)
    echo "Unknown option: $1" >&2
    echo "Usage: $0 [claude|agy] [--no-config]" >&2
    exit 1
    ;;
  esac
done

case "$target" in
claude) SETTINGS="$HOME/.claude/settings.json" ;;
agy) SETTINGS="$HOME/.gemini/antigravity-cli/settings.json" ;;
esac

mkdir -p "$BIN_DIR"

install -m 755 "$REPO_DIR/claude-status" "$BIN_DIR/claude-status"
install -m 755 "$REPO_DIR/claude-usage" "$BIN_DIR/claude-usage"

python3 - "$SETTINGS" "$target" <<'EOF'
import json, os, sys

path, target = sys.argv[1], sys.argv[2]
os.makedirs(os.path.dirname(path), exist_ok=True)
try:
    with open(path) as f:
        d = json.load(f)
except FileNotFoundError:
    d = {}

status_line = {
    "type": "command",
    "command": "$HOME/.local/bin/claude-status",
}
if target == "claude":
    status_line["padding"] = 0

d.setdefault("statusLine", {}).update(status_line)

with open(path, "w") as f:
    json.dump(d, f, indent=2, ensure_ascii=False)
    f.write("\n")
EOF

echo "installed:"
echo "  $BIN_DIR/claude-status"
echo "  $BIN_DIR/claude-usage"
echo "  $SETTINGS (statusLine updated)"

# 터미널에서 실행했으면 바로 요소 선택 화면을 연다
if [ "$open_config" = "1" ] && [ -t 0 ] && [ -t 1 ]; then
  if [ "$target" = "agy" ]; then
    "$BIN_DIR/claude-status" --config --plan agy
  else
    "$BIN_DIR/claude-status" --config
  fi
else
  if [ "$target" = "agy" ]; then
    echo "요소 선택: claude-status --config --plan agy"
  else
    echo "요소 선택: claude-status --config"
  fi
fi
