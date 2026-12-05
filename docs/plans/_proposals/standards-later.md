---
status: proposed
---
# Standards: later work and open decisions

## Later

Not broken down yet; IDs only.

- **4.5** axe on the popup.
- **4.6** reflow at 320px and zoom 200%, 24px targets, dialog focus.
- **4.7** perf budgets.
- **4.8** Vale (with `docs/style/naming.md`'s glossary as the substitution source; its "there is no script" line goes).
- **4.9** docs-sync gaps: wire-contract codes test, tracker check, guide placeholders, PR checkbox removal, E5 table test (the CI wiring part is S6). `CONTRIBUTING.md`'s release-checklist usability check and the PR-template docs checkbox replacement land here.
- **Stage 5** (not in scope now): the Advanced page (`C3`/`C4`), notifications, scheduler, uploads, calendars, mail, upstream MCP, coding agent, routing, Audit → Decisions, usability checks, and `docs/reference/settings/advanced.md`.

## Open owner decisions

- **Budget percentages.** `model-gateway/task.rs` 75/90, `admin/budget_watch.rs` 80/100, `tetera-proto/alerter.rs` 90/100 and 75/80/90/100: do not merge; each gets its own named constant. The final split is open.
- **Task tracker.** Decided 2026-12-05: removed; [_index.md](../_index.md) is generated from the plans.
- **CODEOWNERS.**
