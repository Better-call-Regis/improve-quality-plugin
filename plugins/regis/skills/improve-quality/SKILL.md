---
name: improve-quality
description: Fixes the top issues of the Regis roadmap in a batch (the whole roadmap by default), one sub-agent per repository, opens one PR per repository detailing the fixes, reports the approved false positives, then gives a recap and offers to update the specs or record the fixes in an ADR. Started with the improve-quality command.
argument-hint: "[count] [--repo owner/name]... [--base branch] [--draft]"
disable-model-invocation: true
---

# /improve-quality — fix the Regis roadmap in a batch

This skill orchestrates. The rules for fixes and false positives are those of the `regis`
skill (sections 2 and 2b): apply them as they are, without relaxing them.

Talk to the user, and write the recap, in the user's language. Commits, PRs, specs and ADRs
follow each repository's conventions (language included); without a convention, use the
user's language.

## Parameters

Read from the command arguments or the user's request:

| Parameter | Default | Effect |
|---|---|---|
| `count` | all | The first N roadmap items, in Regis's order, across all repositories. |
| `--repo owner/name` (repeatable) | all repositories | Limits to the given repositories; `count` applies after this filter. |
| `--base branch` | remote's default branch | Starting branch and PR target. |
| `--draft` | no | Opens the PRs as drafts. |

## 1. Prepare

1. Check the `regis` MCP server (`regis` skill, step 0). If it is missing, stop.
2. `get_roadmap()` (or `get_roadmap(repository)` for a single `--repo`). If the roadmap is
   empty or was never generated, say so and stop.
3. Keep the items to handle: Regis's order, `--repo` filter, then the first `count`.
   Drop an item whose locations are all resolved or reported as false positives.
4. Group by `repository`.
5. Find each repository's local clone: the current folder and its subfolders up to
   3 levels deep, comparing `git remote get-url origin` with `owner/name` (SSH or HTTPS,
   GitHub or GitLab). For a repository that cannot be found:
   1. **Ask the user for the path** to their clone (in a single question listing every
      missing repository). Check the given path (matching `origin` remote); if it does not
      match, say so and ask again.
   2. If the user says the repository is not on the machine, **ask whether to clone it**, and
      where (default: next to the other clones). Clone only with their approval.
   3. With neither a path nor an accepted clone, exclude the repository and note it in the recap.
6. Check the PR tool: `gh` (GitHub) or `glab` (GitLab), authenticated (`gh auth status`).
   Without it, sub-agents commit and push, and the recap gives the PR creation links.
7. Present the plan and **wait for the user's approval**: per repository, the local path,
   the base branch, the number of items and the first 3 (rank, level, title); the total.
   Warn if the batch is large (more than 20 items in one repository): offer to reduce
   `count`. This approval covers the commits, the push and the opening of PRs for this batch,
   never a merge.

## 2. Start one sub-agent per repository

- **Several repositories**: one sub-agent per repository, started **in parallel** if the host
  tool allows it (Claude Code: Agent tool; Codex and others: their sub-agents). Without
  sub-agents, handle the repositories one after another with the same instructions.
- **A single repository**: still a sub-agent if possible, to keep the main context light;
  otherwise in the session.
- Each sub-agent receives **the full content** of `references/worker.md` (same folder as this
  skill), plus: the repository, its local path, the base branch, `--draft`, today's date,
  the language to use when the repository has no convention, and the ordered list of items
  (`id`, `rank`, `title`, `kind`, `priority_level`).
  The sub-agent does not see this conversation: everything it needs is in that message.
- Wait for every report. A failed sub-agent does not stop the others: mark its repository
  as failed, with the reason.

## 3. False positives to approve

Sub-agents report nothing themselves: they return **candidates** with their evidence. Present
them to the user, grouped by repository: item, location (`path:line`), justification,
evidence, confidence. For each accepted candidate, call `report_false_positive` (`regis`
skill, section 2b) and note the returned `state`.
Rejected candidate: leave it in the roadmap and note it. If the `report_false_positive` tool
does not exist on the server, list the candidates so they can be reported from the portal.

## 4. Recap

Follow `references/recap.md`. Numbers come from the sub-agents' reports and the
`report_false_positive` calls, never estimated.

## 5. Specs or ADR

For each repository with a PR, follow `references/specs-adr.md`: offer the user to update the
repository's specs or, if it has none, to add an ADR that records the fixes. Nothing is
written without their approval; whatever is accepted is committed and pushed to the
repository's PR branch.

## Rules

- Regis's order is kept within each repository; no item added outside the selection.
- Never merge, never push to the base branch, never `--force`.
- Never say an issue is resolved in Regis: the PR fixes it, the next audit confirms it.
- A single PR per repository per run; running the command again creates a new branch.
