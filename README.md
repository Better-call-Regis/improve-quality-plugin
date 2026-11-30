<img src="plugins/regis/assets/logo.svg" alt="better call Regis" width="320">

# improve-quality-plugin

[Regis](https://www.bettercallregis.com/en) is the quality manager for your software: it audits
the code of all your software (bugs, maintainability defects, security flaws) and delivers a
**prioritized roadmap**. This plugin puts that roadmap in the hands of your coding agents:

- the **Regis MCP server** (`https://mcp.bettercallregis.com/mcp`, HTTP + OAuth):
  `get_roadmap` (issues to fix, in order), `get_roadmap_item` (explanation, recommendation,
  locations and code snippets) and `report_false_positive` (report a false positive with
  evidence; Regis reviews every report. Not yet available on every server version: the skill
  works without it);
- the **`regis` skill**, which teaches the agent to fix issues in order, one commit per issue,
  and to report a false positive only with evidence in the code;
- the **`improve-quality` command**, which fixes the roadmap in batches (see below).

Example: "Fix the first 3 issues on the Regis roadmap."

The skills are written once (`plugins/regis/skills/`, Agent Skills format); each tool only
gets a thin manifest.

## Installation

### Claude Code
```
/plugin marketplace add better-call-regis/improve-quality-plugin
/plugin install regis@better-call-regis
```
Then `/mcp` → `regis` → authenticate.

### Codex
```
codex plugin marketplace add better-call-regis/improve-quality-plugin
```
Then in `codex`: `/plugins` → Regis → install, and open a new session.
OAuth is requested at install time (`policy.authentication: ON_INSTALL`).

### Gemini CLI
```
gemini extensions install https://github.com/better-call-regis/improve-quality-plugin
```

### OpenCode, Cursor, Copilot and others
```
./install.sh
```
or manually:
- skills: `npx skills add better-call-regis/improve-quality-plugin -g`
- OpenCode MCP (`opencode.json`):
  `"mcp": { "regis": { "type": "remote", "url": "https://mcp.bettercallregis.com/mcp", "enabled": true } }`
  then `opencode mcp auth regis`
- Cursor MCP (`~/.cursor/mcp.json`):
  `{ "mcpServers": { "regis": { "url": "https://mcp.bettercallregis.com/mcp" } } }`
- VS Code / Copilot MCP (`.vscode/mcp.json`):
  `{ "servers": { "regis": { "type": "http", "url": "https://mcp.bettercallregis.com/mcp" } } }`

## Layout

| File | Read by |
|---|---|
| `.claude-plugin/marketplace.json` | Claude Code (and the Codex app, for compatibility) |
| `.agents/plugins/marketplace.json` | Codex |
| `plugins/regis/plugin.json` + `mcp.json` | Codex (portable agent-plugins.org format) |
| `plugins/regis/.claude-plugin/plugin.json` + `.mcp.json` | Claude Code |
| `plugins/regis/.devin-plugin/plugin.json` | Devin |
| `gemini-extension.json` + `GEMINI.md` | Gemini CLI |
| `plugins/regis/skills/` | all |

The MCP server is declared twice (portable `mcp.json` with `type: streamable-http` and an OAuth
block, `.mcp.json` in Claude Code format with `type: http`): keep both URLs in sync.

## The improve-quality command

```
/regis:improve-quality                    # the whole roadmap
/regis:improve-quality 10                 # the first 10 issues
/regis:improve-quality 5 --repo acme/shop --base develop --draft
```

(Claude Code prefixes a plugin's skills with the plugin name; in Codex and other agents,
ask "run improve-quality on the first 10 issues".)

1. Reads the roadmap, keeps the first N issues, finds the local clone of each repository and
   presents the plan: **nothing starts without your approval**.
2. Starts **one sub-agent per repository**, in parallel, each in its own worktree:
   one commit per issue, tests and lint, then **one PR per repository** detailing each fix.
   Never merges.
3. Shows you the false positives it found, with their evidence; only the ones you accept
   are reported to Regis.
4. Gives a recap: issues resolved in the PRs, partial, not fixed, false positives, by
   repository, by type and by level.
5. Offers to update the repository's specs when a fix changes a behavior or, if there are no
   specs, to add an ADR (`docs/adr/NNNN-regis-fixes-<date>.md`) that records the fixes.
   Whatever you accept is added to the PR.

Requirements: `gh` (or `glab`) authenticated. If a repository can't be found under the current
folder, the agent asks for its path, then offers to clone it if it isn't on the machine.

## The morning Regis check-in

The skill asks the agent to check the roadmap during the first session of the day on a
repository. It triggers on its description, which isn't guaranteed: to make it systematic,
add to the project's `AGENTS.md` (or `CLAUDE.md`):
"At the start of the day, do the Regis check-in (regis skill)."

## Releasing a new version

Bump `version` in `plugins/regis/plugin.json`, `plugins/regis/.claude-plugin/plugin.json`,
`plugins/regis/.devin-plugin/plugin.json` and `gemini-extension.json`.

## License

The code in this repository (skills, manifests, scripts) is licensed under [MIT](LICENSE).
The Regis and Better Call Regis names and the logo remain the property of Diag n'Grow and are
not covered by this license. Using the Regis MCP server requires a Regis account.

## Privacy

Regis privacy policy: https://www.bettercallregis.com/en/privacy
