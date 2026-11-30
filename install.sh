#!/usr/bin/env bash
# Installe le MCP Regis et le skill pour les agents présents sur la machine.
# Usage : ./install.sh            (installation globale, utilisateur)
set -euo pipefail

URL="https://mcp.bettercallregis.com/mcp"
REPO="better-call-regis/improve-quality-plugin"
has() { command -v "$1" >/dev/null 2>&1; }

echo "→ Skill (tous les agents compatibles Agent Skills)"
npx -y skills add "$REPO" -g || echo "  ⚠ npx skills a échoué, voir README (installation manuelle)"

if has claude; then
  echo "→ Claude Code"
  claude mcp add --scope user --transport http regis "$URL" || true
  echo "  OAuth : lancer /mcp dans Claude Code"
fi

if has codex; then
  echo "→ Codex"
  codex mcp add regis --url "$URL" || true
  codex mcp login regis || echo "  OAuth : relancer 'codex mcp login regis'"
fi

if has opencode; then
  echo "→ OpenCode : ajouter dans ~/.config/opencode/opencode.json :"
  echo '  "mcp": { "regis": { "type": "remote", "url": "'"$URL"'", "enabled": true } }'
  echo "  puis : opencode mcp auth regis"
fi

if has gemini; then
  echo "→ Gemini CLI"
  gemini extensions install "https://github.com/$REPO" || true
fi
