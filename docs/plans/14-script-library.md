---
status: accepted
---
# 14. Script library
Goal: let the owner keep a library of reviewed, hash-pinned scripts that finished tasks can draft and later requests match and run through the executor with a signed approval.
Branch: agent/script-library
Base: agent/executor
Previous: [13. Executor](13-executor.md) · Next: none · Index: [_index.md](_index.md)

## Context
- Source: the old `14-script-library.md` ("Phase 10: script library", branch `feat/script-library`, deferrable, coarse): P10.1 to P10.10 and P8.7 (moved here from the old Phase 8), 11 open steps. They are the bullets under "Outline", word for word. Ticked before the rewrite: none.
- Part of [the tiered routing plan](_reference/tiered-routing.md) (gates and assumptions; its rules are under "Rules for the routing plans" there; the old intro pointed at "How to run, Owner gates and Assumptions") and [the design](_reference/tiered-routing-design.md) (the design wins on behaviour; the plan wins on order).
- Deferrable: starts only when the owner asks. Old rule: expand at plan start. It needs plan 13 (the executor, the old Phase 9) and G11. Library thresholds (`match_min`, `fit_min`, `candidates`, `demote_below`, `retire_after_failures`) go in `constants.rs`, bounds in `tetera-proto`.
- Dependencies on other plans: plan 13 ([13. Executor](13-executor.md)) for sandbox runs (P10.2) and signed runs (P10.7); plan 09 ([09. Agents with MCP tools](09-agents.md)) for the task tables and finished tasks (P10.3); the decider `choice` and `noul` modes (P10.5) come from plans 06 to 08. P8.7 (the script review page) is an admin page that ships only with this plan, after P10.4. Plan 02 ([02. Constants](02-constants.md)) may have moved `constants.rs` values; re-find them at detail time.
- Conflicts with ADR 0059 (accepted; removed CPA, its sign-in and the `managed` provider; search providers are admin-added): the grep for `cpa`, `searxng`, `managed` and `subscription` over the old text finds none.
- Old step IDs sit in "after ..." clauses; at detail time they become file order, and a dependency on another plan stays here in Context.

## Steps
- [ ] 1. Gate G11: the owner promotes each script and the go-live bar is met
  Files: none
  Change: none; check only. Ask the owner if the check fails.
  Commit: none (the tick goes in the next step's commit)
  Done when: the owner confirms in chat that the go-live bar is met and names the first script to promote.
  Risk: none.
  Escalate if: the check fails: stop and ASK USER.

- [ ] 2. Detail this plan against main
  Files:
    - Modify: `docs/plans/14-script-library.md`
  Change: turn each bullet under "## Outline" into full steps in the Target format of docs/plans/CONTEXT.md, checked against the code with @explore. Insert them after this step, numbered from 3; add gate and CI gate steps where needed; delete "## Outline".
  Commit: `docs(docs): detail plan 14`
  Done when: `scripts/plan-index.sh --lint docs/plans/14-script-library.md && scripts/plan-index.sh --check` exits 0, and every old ID from the Outline appears in a step title.
  Risk: the code has moved on since the outline was written; the steps follow the code, not the outline.
  Escalate if: a step needs a decision that no ADR, design or `_reference/` file records: ASK USER.

## Outline
- **P10.1** `feat(server): add the script catalog and entry format` · sonnet · folder with `SCRIPT.md`, `inputs.json`, `run.*`, `tests/`, `manifest.yaml`; hash.
- **P10.2** `feat(executor): run tests for a draft in a sandbox` · sonnet · no network beyond the manifest's hosts.
- **P10.3** `feat(server): author drafts from finished tasks` · sonnet · `library.author` never sees fetched pages or tool output.
- **P10.4** `feat(admin): review, promote, edit and reject scripts (API)` · sonnet · only the owner promotes; hash pinned.
- **P10.5** `feat(model-gateway): match requests to scripts in shadow` · sonnet · decider `choice` over all entries (hosted Jev up to 255 options per question, self-hosted passes of 52) with a keyword prefilter above that, then `noul`; no embeddings.
- **P10.6** `feat(server): fill inputs and validate against the schema` · sonnet
- **P10.7** `feat(server): run a matched script with a signed approval` · sonnet · dry-run first for writing scripts.
- **P10.8** `feat(server): track success, demote and retire scripts` · sonnet
- **P10.9** `test(server): unpromoted or changed scripts do not run` · sonnet · ADR 0016 "Defend".
- **P10.10** `docs(adr): amend 0016, 0054, 0039, 0040 for the library` · haiku · one commit each.
- **P8.7** `feat(admin): add script review` · sonnet · after P10.4 · only when Phase 10 ships.

## Out of scope
- Other plans: agents (09), the admin routing pages (10), the MCP server registry (12), the executor itself (13).
- Embeddings for matching.
- Changing or accepting an ADR beyond the amendments in P10.10; `.github/` and repository settings.
