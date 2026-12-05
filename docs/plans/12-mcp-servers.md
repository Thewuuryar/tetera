---
status: accepted
---
# 12. MCP server registry
Goal: let the owner register each further MCP server and its credentials in the admin and manage them in admin pages, with no credential ever returned or shown again.
Branch: agent/mcp-servers
Base: agent/audit-viewer
Previous: [11. Audit viewer](11-audit-viewer.md) · Next: [13. Executor](13-executor.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `12-mcp-servers.md` ("MCP server registry", branch `agent/mcp-servers`, `Goal: TBD in step 14`): P5A.16 and P8.6g, both open, are the bullets under "Outline", word for word. Ticked before the rewrite: none. P5A.16 moved here from the old Phase 5A (now [the archived MCP gateway plan](_archive/mcp-gateway.md)); P8.6g moved here from the old Phase 8 ([10. Admin routing UI](10-admin-routing-ui.md)).
- Part of [the tiered routing plan](_reference/tiered-routing.md) (gates and assumptions; its rules are under "Rules for the routing plans" there) and [the design](_reference/tiered-routing-design.md) (the design wins on behaviour; the plan wins on order).
- The checklist for each further MCP server is [G16 in the MCP gateway plan](_archive/mcp-gateway.md#g16-checklist-for-each-further-mcp-server). Every further server, its credentials and its egress destination are a separate owner approval against it (one gate per destination).
- Deferrable: not part of the web search track (old W3) and not part of W6; it starts only after the owner approves the first third-party server (G16), and needs the MCP gateway (P5A.6, archived) and the admin pages of plan 10.
- New dependency: P5A.16 adds `rmcp` (the Rust MCP client) to the front and the upstream-MCP tool kind to its registry. Per AGENTS.md a new dependency needs an ADR and the owner's approval (`cargo deny check` must pass); the Detail step's Escalate if covers it.
- ADR 0059 (accepted) tool toggles apply to any new MCP server: every tool has a toggle `tool:<name>` and a manifest, and egress goes through the shared `mcp-tools` source; plan 01 ([01. Extension manifests](01-extension-manifests.md)) builds both. The steps here must use them, not invent their own.
- Conflicts with ADR 0059 (removed CPA, its sign-in and the `managed` provider; search providers are admin-added): the grep for `cpa`, `searxng`, `managed` and `subscription` over the old text finds none.
- Old step IDs sit in "after ..." clauses; at detail time they become file order, and a dependency on another plan stays here in Context.

## Steps
- [ ] 1. Gate G16: the owner approves the first further MCP server against the checklist
  Files: none
  Change: none; check only. Ask the owner if the check fails.
  Commit: none (the tick goes in the next step's commit)
  Done when: the owner confirms in chat that the first further MCP server, its credentials and its egress destination pass the G16 checklist (the 10 points in the archived MCP gateway plan, linked in Context).
  Risk: none.
  Escalate if: the check fails: stop and ASK USER.

- [ ] 2. Detail this plan against main
  Files:
    - Modify: `docs/plans/12-mcp-servers.md`
  Change: turn each bullet under "## Outline" into full steps in the Target format of docs/plans/CONTEXT.md, checked against the code with @explore. Insert them after this step, numbered from 3; add gate and CI gate steps where needed; delete "## Outline".
  Commit: `docs(docs): detail plan 12`
  Done when: `scripts/plan-index.sh --lint docs/plans/12-mcp-servers.md && scripts/plan-index.sh --check` exits 0, and every old ID from the Outline appears in a step title.
  Risk: the code has moved on since the outline was written; the steps follow the code, not the outline.
  Escalate if: a step needs a decision that no ADR, design or `_reference/` file records: ASK USER. ASK USER before a step adds `rmcp` or another new dependency (AGENTS.md: ADR and owner approval, `cargo deny check`), and before a step adds a container, image or published port.

## Outline
- **P5A.16** `feat(admin): register MCP servers and their credentials` · sonnet · after G16 approves the first third-party server, P5A.6
  Deferred: not part of W3. Files: `services/admin/src/{mcp,secrets,db}.rs` (new `mcp.rs`), a migration, one route line each in `lib.rs`, `docs/openapi/admin.v1.yaml`, tests; the front gains `rmcp` and the upstream-MCP tool kind (an owner-approved dependency, G16, with its own step).
  Do: when it runs: a table of servers (name, transport, address or command, enabled), an API to create, list, update and delete them, each credential stored as provider keys are and sent only to the front, never returned; each change is an admin action; the G16 checklist in the PR.
  Accept: a credential never appears in any response, log or audit attribute; an unregistered server cannot be called; OpenAPI test passes. Gate: each new server is a separate owner approval.
- **P8.6g** `feat(admin): add MCP server registry pages` · sonnet · after P5A.16 · not part of W6 · register servers and credentials (write-only fields: a credential is never shown again after saving), enable, disable and remove (removal drops the credential and the server's egress entries), each server's egress status from `GET /egress/status`.

## Out of scope
- Other plans: the admin routing pages (10), the audit viewer (11), the executor (13), the script library (14).
- Any MCP server other than the one the owner approves at G16; the MCP gateway's native `search` and `fetch` (archived, done).
- Changing or accepting an ADR; `.github/` and repository settings.
