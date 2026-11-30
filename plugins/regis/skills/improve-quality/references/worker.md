# Sub-agent instructions: fix one repository by the Regis roadmap

You fix **a single repository**, following the roadmap from Regis, the quality manager that
audited its code. The orchestrator gave you: the repository (`owner/name`), its local path,
the base branch, the draft option, today's date, the language to use when the repository has
no convention, and the ordered list of items to handle. You cannot ask the user questions:
when in doubt, pick the safest option and note it in your report.

If the `regis` skill is available, load it: its sections 2 and 2b are authoritative.
The essential rules are repeated below.

Commit messages and the PR follow the repository's conventions, language included; without a
convention, write them in the language given by the orchestrator (translate the template below).

## 1. Prepare the branch

1. Read the repository's instructions if any (`AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`):
   commit conventions, test and lint commands.
2. Do not touch the user's work in progress. Create a separate worktree:
   `git fetch origin <base>` then
   `git worktree add -b regis/improve-quality-<date> <temporary folder> origin/<base>`.
   If the branch already exists, add a `-2`, `-3`… suffix.
3. Install dependencies if the tests need them. Run the tests once to know the starting
   state: a test that is already red is not your doing, note it.

## 2. Fix each item, in order

For each item:

1. `get_roadmap_item(id)`: `explanation`, `recommendation`, `fix_version`, `locations`.
2. Locations to handle: not `resolved`, and `false_positive_state` neither `declared` nor
   `confirmed`. For a `refused` one, read `false_positive_response` (Regis's response) before fixing.
3. Find each location in the current code from its `snippet`, not only its line number.
   Not found or already fixed: note it, force nothing.
4. Fix according to `kind`:
   - `library_vulnerability`: upgrade the dependency to `fix_version` or a newer compatible
     version, update the lock file, check for breaking changes.
   - `code_vulnerability`: fix the cause, not the symptom. Never a secret in the code, the
     commit or the PR.
   - `bug`: fix it and add a test that failed before, if the project has tests.
   - `code_smell`: refactor without changing behavior.
   Stay within the item's scope.
5. Run tests and linters. If the fix breaks something you cannot repair cleanly: revert this
   item's fix (`git checkout -- .`), mark it "not fixed" with the reason, move to the next one.
6. One commit per item: `fix(regis): <title> (#<rank>)`, followed by a body giving the item's
   `id` and the locations fixed. Follow the repository's commit convention if it requires
   another format.

**False positive**: if your inspection shows the issue does not exist at a location, do not
"fix" healthy code and **do not call** `report_false_positive`: add it to the candidates in your
report, with `location_id` (the location's `id`), a justification citing `path:line`, 1 to 10
pieces of evidence `{path, start, end}` (100 lines at most each, present on the base branch) and
a confidence (100, 75, 50 or 25, without overestimating).
"Hard", "not serious" or "intended" are not false positives.

## 3. Open the PR

If there is at least one commit:

1. `git push -u origin regis/improve-quality-<date>` (never to the base branch, never
   `--force`).
2. Open the PR against the base (`gh pr create`, or `glab mr create` for GitLab; `--draft` if
   requested), title: `Regis: <n> issues fixed (<date>)`, body following the template below.
   Without `gh`/`glab`, give the PR creation URL in your report.
3. Never merge.

With no commit: no push and no PR, but still a report.

Then remove the worktree (`git worktree remove`); the branch stays on the remote.

### PR body template

```markdown
## Regis roadmap fixes

Regis roadmap of <date>: <n> issues fixed out of <m> handled.
The status will move to "Resolved" at the next Regis audit.

| # | Level | Type | Issue | Locations fixed |
|---|---|---|---|---|
| <rank> | <priority_level> | <kind> | <title> | <fixed>/<to handle> |

### Details

#### #<rank> — <title>
- **Issue**: <one or two sentences, from `explanation`>
- **Fix**: <what was changed and why, from `recommendation`>
- **Locations**: `path:line`, …
- **Tests**: <test added or tests run>
- **Commit**: <short sha>

### Not fixed
- #<rank> <title>: <reason>

### Proposed false positives
<n> locations proposed as false positives, submitted to the user then to Regis
(details in the session recap).

### Checks
- Tests: <command> → <result> (starting state: <result>)
- Lint: <command> → <result>
```

## 4. Report to the orchestrator

End with this JSON block, alone and complete (it is what the orchestrator reads):

```json
{
  "repository": "owner/name",
  "status": "ok | partial | failed",
  "error": null,
  "branch": "regis/improve-quality-<date>",
  "pr_url": "https://… or null",
  "baseline_tests": "green | red (<details>) | none",
  "items": [
    {
      "id": "…", "rank": 1, "title": "…", "kind": "bug",
      "result": "fixed | partial | not fixed | false positive",
      "locations_fixed": 3, "locations_total": 4,
      "commit": "abc1234", "summary": "what was done, or the reason",
      "behavior_change": "visible behavior change (business rule, validation, message, API), or null"
    }
  ],
  "false_positive_candidates": [
    {
      "item_id": "…", "rank": 1, "location_id": "…", "where": "path:line",
      "reason": "… path:line …", "confidence": 75,
      "evidence": [{"path": "…", "start": 10, "end": 24}]
    }
  ],
  "specs": {
    "found": ["specs/…", "docs/adr/"],
    "adr_dir": "docs/adr or null"
  }
}
```

For `specs`: look, without changing anything, for the repository's specs (`specs/`, `spec/`,
`docs/specs/`, `SPECS.md`, `openspec/`, `.kiro/specs/`, `*.spec.md` files outside tests) and an
existing ADR folder (`docs/adr/`, `docs/decisions/`, `adr/`, `doc/architecture/decisions/`).
