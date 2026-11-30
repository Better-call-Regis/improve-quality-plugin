#!/usr/bin/env bash
# Installs the Regis MCP server and skills for the agents found on this machine.
# Usage: ./install.sh            (global, user-level install)
set -euo pipefail

URL="https://mcp.bettercallregis.com/mcp"
REPO="better-call-regis/improve-quality-plugin"
has() { command -v "$1" >/dev/null 2>&1; }

echo "→ Skills (every Agent Skills compatible agent)"
npx -y skills add "$REPO" -g || echo "  ⚠ npx skills failed, see README (manual install)"

if has claude; then
  echo "→ Claude Code"
  claude mcp add --scope user --transport http regis "$URL" || true
  echo "  OAuth: run /mcp in Claude Code"
fi

if has codex; then
  echo "→ Codex"
  codex mcp add regis --url "$URL" || true
  codex mcp login regis || echo "  OAuth: run 'codex mcp login regis' again"
fi

if has opencode; then
  echo "→ OpenCode: add to ~/.config/opencode/opencode.json:"
  echo '  "mcp": { "regis": { "type": "remote", "url": "'"$URL"'", "enabled": true } }'
  echo "  then: opencode mcp auth regis"
fi

if has gemini; then
  echo "→ Gemini CLI"
  gemini extensions install "https://github.com/$REPO" || true
fi
