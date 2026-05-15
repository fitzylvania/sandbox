#!/usr/bin/env bash
set -euo pipefail

ROOT="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
KIT_DIR="$ROOT/.ai-dev-kit"
MCP_ENTRY="$KIT_DIR/repo/databricks-mcp-server/run_server.py"
VENV_PYTHON="$KIT_DIR/.venv/bin/python"

if [ -x "$VENV_PYTHON" ] && [ -f "$MCP_ENTRY" ]; then
  exit 0
fi

echo "[dbx-ai-dev-kit] bootstrapping into $KIT_DIR ..."

DEVKIT_TOOLS=claude \
DEVKIT_PROFILE="${DEVKIT_PROFILE:-DEFAULT_PROFILE}" \
DEVKIT_SKILLS_PROFILE="${DEVKIT_SKILLS_PROFILE:-analyst}" \
DEVKIT_SCOPE=project \
DEVKIT_FORCE=true \
AIDEVKIT_HOME="$KIT_DIR" \
DATABRICKS_TOKEN="${DATABRICKS_TOKEN:-skip}" \
bash <(curl -fsSL https://raw.githubusercontent.com/databricks-solutions/ai-dev-kit/main/install.sh) </dev/null

echo "[dbx-ai-dev-kit] done."
