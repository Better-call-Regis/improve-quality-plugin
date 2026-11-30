# /improve-quality recap

Numbers come from the sub-agents' JSON reports and the `report_false_positive` responses.
An unknown value is written "?", never estimated. Write the recap in the user's language
(translate the template).

Definitions:
- **Issue resolved in a PR**: item whose result is `fixed` (all its locations to handle were
  fixed). `partial` is counted separately.
- **Locations fixed**: sum of `locations_fixed`.
- **False positives**: candidates proposed, accepted by the user and reported to Regis
  (with their `state`, `declared` = awaiting review), rejected by the user.

## Template

```markdown
## Regis — recap of <date>

**<resolved> issues resolved in <nb PRs> PRs**, out of <handled> handled
(<partial> partial, <not fixed> not fixed), <locations> locations fixed.
False positives: <reported> reported to Regis, <rejected> rejected by you.

| Repository | PR | Resolved | Partial | Not fixed | False positives reported | Tests |
|---|---|---|---|---|---|---|
| owner/name | [#12](url) | 5 | 1 | 1 | 2 | green |
| **Total** | <nb PRs> | … | … | … | … | |

By type: bugs <n>, maintainability <n>, code flaws <n>, libraries <n>.
By level: critical-urgent <n>, urgent <n>, normal <n>, low <n>, very low <n>.

### To look at
- <repository>: <item not fixed or partial> — <reason>
- <repository>: tests already red before the fixes (<details>)
- <repository>: sub-agent failed — <reason>

### Next steps
- Review and merge the PRs; the next Regis audit will move the issues to "Resolved".
- False positives awaiting Regis's review: <n>.
```

Keep the table even for a single repository. Omit "To look at" if it is empty.
