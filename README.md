<img src="plugins/regis/assets/logo.svg" alt="better call Regis" width="320">

# improve-quality-plugin

[Regis](https://www.bettercallregis.com/) est le responsable qualité de vos logiciels : il audite
le code de tous vos logiciels (bugs, défauts de maintenabilité, failles de sécurité) et fournit
une **feuille de route priorisée**. Ce plugin la met entre les mains de vos agents de code :

- le **MCP Regis** (`https://mcp.bettercallregis.com/mcp`, HTTP + OAuth) :
  `get_roadmap` (problèmes à corriger, dans l'ordre), `get_roadmap_item` (explication,
  recommandation, emplacements et extraits de code) et `report_false_positive` (signaler un
  faux positif preuves à l'appui ; Regis vérifie chaque signalement — encore seulement sur
  `develop` côté serveur, le skill s'en passe s'il est absent) ;
- le **skill `regis`**, qui apprend à l'agent à corriger les problèmes dans l'ordre,
  un commit par problème, et à ne signaler un faux positif qu'avec une preuve dans le code ;
- la **commande `improve-quality`**, qui corrige la feuille de route en lot (voir plus bas).

Exemple : « Corrige les 3 premiers problèmes de la feuille de route Regis. »

Le skill est écrit une seule fois (`plugins/regis/skills/regis/SKILL.md`, format Agent Skills) ;
chaque outil a seulement un manifeste fin.

## Installation

### Claude Code
```
/plugin marketplace add better-call-regis/improve-quality-plugin
/plugin install regis@better-call-regis
```
Puis `/mcp` → `regis` → authentification.

### Codex
```
codex plugin marketplace add better-call-regis/improve-quality-plugin
```
Puis dans `codex` : `/plugins` → Regis → installer, et ouvrir une nouvelle session.
L'OAuth est demandée à l'installation (`policy.authentication: ON_INSTALL`).

### Gemini CLI
```
gemini extensions install https://github.com/better-call-regis/improve-quality-plugin
```

### OpenCode, Cursor, Copilot et les autres
```
./install.sh
```
ou à la main :
- skill : `npx skills add better-call-regis/improve-quality-plugin -g`
- MCP OpenCode (`opencode.json`) :
  `"mcp": { "regis": { "type": "remote", "url": "https://mcp.bettercallregis.com/mcp", "enabled": true } }`
  puis `opencode mcp auth regis`
- MCP Cursor (`~/.cursor/mcp.json`) :
  `{ "mcpServers": { "regis": { "url": "https://mcp.bettercallregis.com/mcp" } } }`
- MCP VS Code / Copilot (`.vscode/mcp.json`) :
  `{ "servers": { "regis": { "type": "http", "url": "https://mcp.bettercallregis.com/mcp" } } }`

## Structure

| Fichier | Lu par |
|---|---|
| `.claude-plugin/marketplace.json` | Claude Code (et l'app Codex, en compatibilité) |
| `.agents/plugins/marketplace.json` | Codex |
| `plugins/regis/plugin.json` + `mcp.json` | Codex (format portable agent-plugins.org) |
| `plugins/regis/.claude-plugin/plugin.json` + `.mcp.json` | Claude Code |
| `plugins/regis/.devin-plugin/plugin.json` | Devin |
| `gemini-extension.json` + `GEMINI.md` | Gemini CLI |
| `plugins/regis/skills/regis/SKILL.md` | tous |

Le MCP est déclaré deux fois (`mcp.json` portable avec `type: streamable-http` et bloc OAuth,
`.mcp.json` au format Claude Code avec `type: http`) : garder les deux URL alignées.

## La commande improve-quality

```
/regis:improve-quality                    # toute la feuille de route
/regis:improve-quality 10                 # les 10 premiers problèmes
/regis:improve-quality 5 --repo acme/shop --base develop --draft
```

(Claude Code préfixe les skills d'un plugin par son nom ; dans Codex et les autres agents,
demander « lance improve-quality sur les 10 premiers problèmes ».)

1. Lit la feuille de route, garde les N premiers, trouve le clone local de chaque dépôt et
   présente le plan : **rien ne démarre sans votre accord**.
2. Lance **un sous-agent par dépôt**, en parallèle, chacun dans un worktree à part :
   un commit par problème, tests et lint, puis **une PR par dépôt** avec le détail de chaque
   correction. Jamais de merge.
3. Vous soumet les faux positifs trouvés, avec leurs preuves ; seuls ceux que vous acceptez
   sont signalés à Regis.
4. Donne le récapitulatif : problèmes résolus dans les PR, partiels, non corrigés, faux
   positifs, par dépôt, par type et par niveau.
5. Propose de mettre à jour les specs du dépôt quand une correction change un comportement,
   ou, sans specs, d'ajouter un ADR (`docs/adr/NNNN-corrections-regis-<date>.md`) qui
   historise les corrections. Ce que vous acceptez est ajouté à la PR.

Prérequis : `gh` (ou `glab`) authentifié. Un dépôt introuvable sous le dossier courant : l'agent demande son chemin, puis propose de le cloner s'il n'est pas sur la machine.

## Le point Regis du matin

Le skill demande à l'agent de consulter la feuille de route à la première session de la
journée sur un dépôt. Il se déclenche sur sa description, ce qui n'est pas garanti : pour
le rendre systématique, ajouter dans l'`AGENTS.md` (ou `CLAUDE.md`) du projet :
« En début de journée, fais le point Regis (skill regis). »

## Publier une nouvelle version

Incrémenter `version` dans `plugins/regis/plugin.json`, `plugins/regis/.claude-plugin/plugin.json`,
`plugins/regis/.devin-plugin/plugin.json` et `gemini-extension.json`.

## Licence

Le code de ce dépôt (skills, manifestes, scripts) est sous licence [MIT](LICENSE).
Le nom Regis, Better Call Regis et le logo restent la propriété de Diag n'Grow et ne
sont pas couverts par cette licence. L'accès au MCP Regis nécessite un compte Regis.

## Confidentialité

Politique de confidentialité de Regis : https://www.bettercallregis.com/en/privacy
