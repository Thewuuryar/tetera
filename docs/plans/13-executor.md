---
status: accepted
---
# 13. Executor
Goal: add an executor service that runs untrusted code and file work for the agent on a separate host, with signed approvals verified on arrival, and deterministic step checks by exit code and tests.
Branch: agent/executor
Base: agent/mcp-servers
Previous: [12. MCP server registry](12-mcp-servers.md) · Next: [14. Script library](14-script-library.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `13-executor.md` ("Phase 9: executor", branch `feat/executor`, deferrable, coarse): P9.1 to P9.6, all open. They are the bullets under "Outline", word for word. Ticked before the rewrite: none.
- Part of [the tiered routing plan](_reference/tiered-routing.md) (gates and assumptions; its rules are under "Rules for the routing plans" there; the old intro pointed at "How to run, Owner gates and Assumptions") and [the design](_reference/tiered-routing-design.md) (the design wins on behaviour; the plan wins on order).
- Deferrable: starts only when the owner asks, after plan 10 (the old Phase 8). Old rule: expand at plan start. It needs plan 09 (agents with MCP tools, the old Phase 6) and G10. The executor runs untrusted code; search and fetch stay on the MCP gateway. It verifies approvals with P5.5's code (the approval verification in `tetera-service`, finished and archived in [research-judge](_archive/research-judge.md)), has no `model-gateway` link and no secrets.
- Dependencies on other plans: plan 09 ([09. Agents with MCP tools](09-agents.md)) for the agent loop, its planner tools and the schema check P6.8 that P9.5 sits beside; plan 12 ([12. MCP server registry](12-mcp-servers.md)) is the Base branch. Plan 02 ([02. Constants](02-constants.md)) may have moved `constants.rs` values; re-find them at detail time.
- A new container or image needs an ADR (AGENTS.md); P9.6 is the ADR amendments, and the Detail step's Escalate if covers the new image and the compose changes (G10).
- Conflicts with ADR 0059 (accepted; removed CPA, its sign-in and the `managed` provider; search providers are admin-added): the grep for `cpa`, `searxng`, `managed` and `subscription` over the old text finds none. Tool toggles `tool:<name>` and the `mcp-tools` egress source of ADR 0059 may apply to the code and file tools of P9.4; the Detail step checks them.
- Old step IDs sit in "after ..." clauses; at detail time they become file order, and a dependency on another plan stays here in Context.

## Steps
- [ ] 1. Gate G10: the owner provides the executor host and hardware and approves the new image
  Files: none
  Change: none; check only. Ask the owner if the check fails.
  Commit: none (the tick goes in the next step's commit)
  Done when: the owner confirms in chat the executor host, its hardware and the new image.
  Risk: none.
  Escalate if: the check fails: stop and ASK USER.

- [ ] 2. Detail this plan against main
  Files:
    - Modify: `docs/plans/13-executor.md`
  Change: turn each bullet under "## Outline" into full steps in the Target format of docs/plans/CONTEXT.md, checked against the code with @explore. Insert them after this step, numbered from 3; add gate and CI gate steps where needed; delete "## Outline".
  Commit: `docs(docs): detail plan 13`
  Done when: `scripts/plan-index.sh --lint docs/plans/13-executor.md && scripts/plan-index.sh --check` exits 0, and every old ID from the Outline appears in a step title.
  Risk: the code has moved on since the outline was written; the steps follow the code, not the outline.
  Escalate if: a step needs a decision that no ADR, design or `_reference/` file records: ASK USER. ASK USER before a step adds a container, image, service, published port or network (an ADR is needed, AGENTS.md).

## Outline
- **P9.1** `feat(proto): add executor work and output types` · haiku
- **P9.2** `feat(executor): add the service, pairing and approval check` · sonnet · public key at pairing, no gateway link, no secrets; G10.
- **P9.3** `feat(compose): add executor-link` · sonnet · optional Tailscale; `check-isolation.sh`.
- **P9.4** `feat(server): add code and file tools that run in the executor` · sonnet · planner tools beside the MCP tools; each call through the judge and a signed approval.
- **P9.5** `feat(server): check steps by exit code and tests` · sonnet · deterministic checks beside the schema check (P6.8).
- **P9.6** `docs(adr): amend 0020, 0054, 0039, 0040 for the executor` · haiku · one commit each; 0020 records the executor as built after the MCP gateway.

## Out of scope
- Other plans: agents with MCP tools (09), the admin pages (10), the MCP server registry (12), the script library (14).
- Search and fetch: they stay on the MCP gateway.
- Changing or accepting an ADR beyond the amendments in P9.6; `.github/` and repository settings.
