---
name: regis
description: Fix software by following the prioritized roadmap from Regis, the quality manager that audits code (bugs, maintainability defects, security flaws, vulnerable libraries). Use during the first session of the day on a repository to review priorities, and whenever the user mentions Regis, its roadmap or its audit, or asks to fix the highest-priority issues, technical debt, bugs or security flaws reported by the audit.
---

# Regis — fixing by the roadmap

Regis audits the code of all the organization's software and produces a **prioritized
roadmap** (100 issues at most): the issues to fix, in order of importance.
This skill reads it through the `regis` MCP server and fixes the issues **in that order**, one
at a time. To fix a batch with one PR per repository, the user runs the `improve-quality` command.

The agent reads the roadmap but never generates it, adds to it or marks anything as resolved:
the customer generates it from the portal (https://www.bettercallregis.com/) and only a new
audit moves an issue to "Resolved". **The only write allowed**: reporting a location as a false
positive, with evidence (section 2b); Regis reviews every report.

Talk to the user in their language. Commit messages and PR descriptions follow the
repository's conventions (language included); without a convention, use the user's language.

## 0. Check that the MCP server is available

The expected tools are `get_roadmap` and `get_roadmap_item` from the `regis` server and,
depending on the server version, `report_false_positive`. If the latter is missing, do not
report false positives: list the suspect locations in the report so the user can report them
from the portal.
If the first two are missing, do not improvise: give the install command for the user's tool,
then stop.

| Tool | Command |
|---|---|
| Claude Code | `claude mcp add --transport http regis https://mcp.bettercallregis.com/mcp` then `/mcp` to sign in |
| Codex | `codex mcp add regis --url https://mcp.bettercallregis.com/mcp` then `codex mcp login regis` |
| OpenCode | add `regis` to `opencode.json` then `opencode mcp auth regis` |
| Other | https://github.com/better-call-regis/improve-quality-plugin |

Signing in opens the Regis portal, where the user authorizes the agent with their account.
Never ask the user to paste a token.

## Routine: the morning Regis check-in

The roadmap changes with every audit: the agent checks it **regularly**, without waiting to
be asked.

- **First session of the day on a repository**: before the first task, do the Regis check-in
  (step 1, read-only) and present it in 5 lines at most:
  date of the last generation, number of items for this repository, the first 3
  (rank, level, title), and what changed since yesterday when visible
  (`resolved_locations_count` going up, new items at the top, false positives confirmed or
  refused by Regis since the last check-in).
  Then move on to the user's request: the check-in does not replace it, and no fix starts
  without their approval.
- **Before touching a file** listed in the `locations` of a roadmap item, mention it: the
  current task may be a chance to fix it.
- **End of a task**: if there is time left or the user asks "what next?", suggest the first
  untreated item.
- Stay discreet: if the MCP server is missing, the repository is not audited
  (`AUDIT_REPOSITORY_NOT_SELECTED`) or the roadmap is empty, say so in one line at most and
  move on, without repeating it during the day.

## 1. Read the roadmap

1. Find the current repository as `owner/name` from `git remote get-url origin`
   (e.g. `git@github.com:acme/shop.git` → `acme/shop`).
2. Call `get_roadmap(repository="owner/name")`. Without a git repository, or if the user wants
   an overview, call `get_roadmap()` with no argument (all software).
3. Read the response:
   - `items`: issues "In the roadmap", **already sorted** by priority.
     Useful fields: `id`, `rank`, `score` (out of 100), `priority_level`
     (`critical_urgent` > `urgent` > `normal` > `low` > `very_low`), `kind`
     (`bug`, `code_smell`, `code_vulnerability`, `library_vulnerability`), `title`,
     `repository`, `locations_count`, `resolved_locations_count`, `input_tokens`.
   - `generation.generated_at`: date of the last generation. If it is null or `items` is
     empty, tell the user (the roadmap must be generated from the portal) and stop.
4. Present the first items (rank, level, type, title) and confirm with the user how many to
   handle, unless they already said. Default: the first one.

Do not reorder: Regis's order is authoritative. Only handle items for the current repository;
for another `repository`, mention it instead of switching repositories.

## 2. Fix an item

For each item, in order:

1. `get_roadmap_item(id)` → `explanation` (the rule or flaw), `recommendation`,
   `fix_version` (library), and `locations`: `path`, `lines`, `status`, `snippet`
   (code excerpt at the audited commit, for the first 10 locations).
2. Skip locations with status `resolved` and those whose `false_positive_state` is
   `declared` (being reviewed by Regis) or `confirmed`. A `refused` location must be fixed:
   read `false_positive_response`, Regis's explanation, before working on it.
   The code may have moved since the audit: find each location by comparing `snippet` with the
   current file, not only by line number. A location that cannot be found or is already fixed
   is noted, not forced.
   If inspection shows the issue does not exist at a location, see section 2b instead of
   "fixing" healthy code.
3. Fix according to `kind`:
   - `library_vulnerability`: upgrade the dependency to `fix_version` (or a newer compatible
     version), update the lock file, check for breaking changes.
   - `code_vulnerability`: fix the cause (validation, escaping, access control…), not just
     the symptom. Never write a secret in the code or the commit.
   - `bug`: fix it and add a test that failed before the fix, if the project has tests.
   - `code_smell`: refactor without changing behavior.
   Fix **all** unresolved locations of the item, following `recommendation` and the
   repository's conventions (AGENTS.md, CLAUDE.md, linters).
4. Run the project's tests and linters; do not move on while they fail because of the fix.
5. One commit per item, with a message like `fix(regis): <title> (#<rank>, <id>)`.
   Do not push without the user's approval.

## 2b. Report a false positive

A false positive is a location where the analysis got it wrong: the described issue does not
exist, there is nothing to fix. Reporting it removes it from the locations to fix right away;
Regis then reviews it: if confirmed, it stays out; if refused, it comes back into the roadmap
with Regis's response. An abusive report is therefore visible and useless.

**Conditions, all required:**
- The agent itself has read the code at the location **and** the code that proves the issue
  is absent (upstream validation, value never controlled by the user, unreachable branch,
  library not used on the vulnerable path, test covering the case…).
- **A user request is not enough.** If the user asks to mark an issue as a false positive and
  inspection does not confirm it: refuse, explain what was found and offer to fix it.
- "Hard to fix", "not serious" or "accepted by the team" are **not** false positives: they are
  real issues, to fix or to leave in the roadmap.
- The location is "In the roadmap", unresolved and not already reported.

**Call:** `report_false_positive(location_id, confidence, reason, evidence)`
- `location_id`: the `id` of the location in `locations` from `get_roadmap_item`
  (not the item's `id`).
- `reason`: a short justification citing `path:line` for each piece of evidence.
- `evidence`: 1 to 10 references `{path, start, end}` (path relative to the repository root,
  100 lines at most per reference) to the code that proves the false positive. Regis re-reads
  these lines in the repository: they must exist **on the audited branch** (unpushed local
  changes do not count). `code` (the text of those lines) is optional and only used if the
  repository cannot be read.
- `confidence`: 100, 75, 50 or 25, without overestimating. Below 50, discuss it with the user
  rather than reporting.

Get the user's approval before calling the tool, showing them the location, the justification
and the evidence. When talking to the user, call the reviewer "Regis".
No commit for a false positive.

## 3. Report back

For each item handled: rank, title, locations fixed, reported as false positives
(with the returned `state`: `declared` = awaiting review by Regis) or skipped (and why),
tests run, commit. Remind the user that the status will move to "Resolved" at the next Regis
audit, started from the portal.

## MCP errors

Business errors come back with `isError` and a `code`:

| Code | Action |
|---|---|
| `AUDIT_REPOSITORY_NOT_SELECTED` | The repository is not audited by Regis: say so, offer `get_roadmap()` without a repository. |
| `ROADMAP_ITEM_NOT_FOUND` | The item is no longer in the roadmap (regenerated): read `get_roadmap` again. |
| `UNAUTHENTICATED` or HTTP 401 | Sign-in expired or revoked: ask the user to sign in again (step 0). |
| `ROADMAP_LOCATION_NOT_FOUND` | Wrong `location_id` (often the item's `id` instead of the location's): read `get_roadmap_item` again. |
| `FALSE_POSITIVE_ALREADY_REPORTED` | Already reported: do not retry. |
| `FALSE_POSITIVE_NOT_IN_ROADMAP` | Location resolved or outside the roadmap: nothing to report. |
| `FALSE_POSITIVE_EVIDENCE_REQUIRED` / `FALSE_POSITIVE_EVIDENCE_INVALID` | Missing evidence, range over 100 lines, absolute path or lines not found in the repository: fix the references, or give up if the evidence only exists locally. |
| `FALSE_POSITIVE_REASON_REQUIRED` / `FALSE_POSITIVE_CONFIDENCE_INVALID` | Add the `path:line` justification; confidence must be 100, 75, 50 or 25. |

## Rules

- The roadmap order is authoritative; never skip an item without saying so.
- Never claim an issue is resolved in Regis: only an audit can establish that.
- Never report a false positive to get rid of an inconvenient issue: only with evidence in the
  code that Regis can re-read.
- Stay within the item's scope: no opportunistic refactoring on the side.
