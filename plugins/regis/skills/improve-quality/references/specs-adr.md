# Specs or ADR after /improve-quality

Goal: keep a lasting record of what the fixes changed. One proposal per repository with a PR,
presented after the recap. **Nothing is written without the user's approval**; they can
accept, edit or reject each proposal. Write in the language of the existing specs or ADRs;
without any, in the user's language (translate the template).

## Case 1 — the repository has specs (`specs.found` not empty, ADR folder excluded)

1. Keep the `fixed` or `partial` items whose `behavior_change` is not null: only those affect
   what a spec describes (business rule, validation, error message, API contract, security
   requirement). A refactoring or a version upgrade with no visible effect does not change a spec.
2. For each one, find the relevant spec (read the specs found) and draft the change in the
   file's format: a new requirement or acceptance criterion, or the correction of a wrongly
   described behavior. Cite the source:
   "Regis fix #<rank> (<date>), PR <url>".
3. Show the proposed changes (file, before/after). Never rewrite a spec beyond what the fix
   justifies.
4. If no fix changes a behavior: say so, and offer the ADR from case 2 instead.

## Case 2 — no specs

Offer an ADR that records the fixes:

- Folder: the existing ADR folder (`specs.adr_dir`), otherwise `docs/adr/`.
- Name: the number following the existing ADRs (`0001` if there are none), in the folder's
  format, e.g. `docs/adr/0007-regis-fixes-<date>.md`.
- Format: that of the existing ADRs if any; otherwise the template below.

```markdown
# <number>. Regis quality fixes of <date>

- Status: accepted
- Date: <date>
- PR: <url>

## Context

Regis, the quality manager that audits the code, ranked this repository's issues in its
roadmap. This batch fixes the first <n>, in priority order.

## Decisions

| # | Level | Type | Issue | Chosen fix |
|---|---|---|---|---|
| <rank> | <priority_level> | <kind> | <title> | <summary> |

<For each fix that changes a behavior or sets a lasting rule
(minimum dependency version, mandatory validation, banned pattern), one paragraph:
the rule to follow from now on and why.>

## Set aside

- False positives reported to Regis: <location> — <short justification>
- Not fixed: <item> — <reason>

## Consequences

<What developers need to know so as not to reintroduce these issues.>
```

## Apply what is accepted

Commit on the repository's PR branch (`regis/improve-quality-<date>`), for example through a
worktree of that branch: `docs(specs): <summary> (Regis <date>)` or
`docs(adr): Regis fixes of <date>`, then push (without `--force`). Add a line to the PR
description: "Specs updated: …" or "ADR: <path>".
A rejected proposal is not written anywhere else.
