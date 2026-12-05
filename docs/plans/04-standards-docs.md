---
status: accepted
---
# 04. Standards docs and workflows
Goal: TBD in step 10
Branch: agent/standards-docs
Base: agent/ui-tokens

## Steps

## S5: extension points and constants docs

Branch `docs/architecture-extension-points`. PR title `docs(docs): extension points, constants and UI rules`.

- [ ] **E5** `docs(docs): the extension points table and its test` · fast
  Files: `docs/architecture.md`, the table test.
  Do: a table of extension points (provider, wire format, native tool or handler, upstream MCP server, library script, feature, container; role deliberately missing) with the code, admin and ADR per row, and a test asserting each row's references exist.
  Accept: `scripts/check-docs.sh` passes; the table test passes.

- [ ] **C5** `docs(docs): the constants and tunables section` · fast
  Files: `docs/architecture.md`.
  Do: a short "Constants and tunables" section: the two files, build-time vs the Advanced page, rules 2-4.
  Accept: `scripts/check-docs.sh` passes.

- [ ] **U5** `docs(docs): ui-ux targets, writing, focus and fixes` · fast
  Files: `docs/style/ui-ux.md`.
  Do: Targets: "WCAG 2.2 AA for both UIs; Apple HIG, Microsoft Fluent and GNOME HIG for the popup's window behaviour." Writing: voice (plain, direct, second person), sentence case, buttons named by verb, dates/numbers in the reader's locale. Focus: stays in the open dialog, returns to the opener. Fixes: the line 38 empty state becomes "popup:"; the stale gap note is rewritten.
  Accept: `scripts/check-docs.sh` passes.

- [ ] **P5** `docs(docs): plan-admin-redesign token wording` · fast
  Files: `docs/plans/_archive/admin-redesign.md`.
  Do: align its token wording with the base+layer split in `ui-ux.md`.
  Accept: `scripts/check-docs.sh` passes.

## S6: standards workflows

Branch `ci/standards-workflows`. PR title `ci(ci): standards workflows and the required checks`. The owner's: agents don't edit `.github/`.

- [ ] **CI** `ci(ci): the standards workflows and required checks` · owner
  Files: `.github/workflows/`.
  Do: make lint a required check; add the visual job with a path filter (runs only when `ui/`, `tokens.css`, templates or `tests/visual/` change); add `third-party-notices --check` to the CI lint job.
  Accept: the three checks run in CI as described.
