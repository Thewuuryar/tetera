---
status: reference
---
# Plan: tiered model routing

Previous: [Audit viewer](../11-audit-viewer.md) · Next: [Phase 0](../05-routing-adr.md) · Index: [_index.md](../_index.md)

Status: proposed, after 1.0. **Order:** [plan-priorities.md](../_archive/priorities.md) runs Phases 4, 5A and 5B (except P5.7 and P5.8) and P8.6a first, as the web search track, with research and judge roles pinned to models; the rest of this plan is track 4, after PII redaction and canaries. Do not start Phase 1 until tracks 1 to 3 have their PRs open. Nothing here is decided until [ADR](../../adr/README.md) for tiered routing (number assigned when written) and the amendments in Phase 0 are accepted. This file and one file per phase in [the tiered-routing folder](../) replace the older local-only classification plan of the same name; the boxes in the phase files track progress.

Design: [design.md](tiered-routing-design.md) (committed in P0.1 from the design file the owner gives the first session). The design wins on behaviour; this plan wins on order. The new ADR has no number until it is written; it takes the next free one (0056 is the egress proxy ADR, 0055 the alerter).

Deferred: every admin web UI task (routing page, decider settings page, dry-run panel, decider comparison, shared-question review, spend views, MCP server and tool permission pages, agent task views) waits for Phase 8, which may start any time after G0 (`claude/trusting-thompson-3vv2sw`, the admin UI overhaul, merged into `main`). Admin backend work from Phase 1 on also waits for G0: new values go straight into `services/admin/src/constants.rs`, which exists only on that branch. Phase 0 (docs) can run before G0. Admin backend API work goes in new modules, without touching `pages.rs`, `web.rs`, `ui/**` or the route table beyond one line per route in `lib.rs`.

Also deferrable: the executor (Phase 9) and the script library (Phase 10, the script review page P8.7 with it) come after Phase 8 and start only when the owner asks. Phases 5A, 5B and 6 ship agents with MCP tools and no executor; the executor and the script library are not needed for them.

## Phases

Plans run in the order of `docs/plans/_index.md`. Each phase maps to the plan file that now holds its steps.

| Phase | Plan | Status |
| --- | --- | --- |
| 0 Records and docs | [05. Tiered routing ADR and docs](../05-routing-adr.md) | accepted |
| 1 Records only | [06. Routing records](../06-routing-records.md) | accepted |
| 2 Shadow | [07. Routing shadow](../07-routing-shadow.md) | accepted (P5.7 and P5.8 moved here from Phase 5B) |
| 3 Auto | [08. Routing Auto](../08-routing-auto.md) | accepted (P5.14 and P5.15 moved here from Phase 5B) |
| 4 Egress proxy | [egress-proxy.md](../_archive/egress-proxy.md) | done (archived) |
| 5A MCP gateway | [mcp-gateway.md](../_archive/mcp-gateway.md) | done (archived); P5A.16 moved to [12. MCP server registry](../12-mcp-servers.md) |
| 5B Research reports and the judge | [research-judge.md](../_archive/research-judge.md) | done (archived) as far as built; P5.7 and P5.8 moved to plan 07, P5.14 and P5.15 to plan 08 |
| 6 Agents with MCP tools | [09. Agents with MCP tools](../09-agents.md) | accepted |
| 7 | none: the script library moved to Phase 10 | not used |
| 8 Admin web UI (deferred) | [10. Admin routing UI](../10-admin-routing-ui.md) | accepted; P8.6g moved to [12. MCP server registry](../12-mcp-servers.md), P8.7 to [14. Script library](../14-script-library.md) |
| 9 Executor (deferrable) | [13. Executor](../13-executor.md) | accepted |
| 10 Script library (deferrable) | [14. Script library](../14-script-library.md) | accepted |

Risks and open questions for the owner: [risks.md](tiered-routing-risks.md).

## Rules for the routing plans

Rules for this plan:

- **Design citations.** When a step cites the design, the brief says: "read only that part. Find it with `grep -n '^##' docs/plans/_reference/tiered-routing-design.md` and read that range (for an ADR amendment, the ADR's row in the design's ADR updates table)."
- **Plan state.** One branch per plan, named in the plan's `Branch:` line and stacked on the branch in its `Base:` line. A plan counts as done when its branch is merged into `main`.
- **ADR amendments.** Each amendment is edited in place with an Amendments line. Decision amendments need the owner's approval in the PR.
- **Budgets.** Token budgets keep working until dollar budgets are switched on.
- **Decider calls.** In the review list, "every model call" includes decider calls.

## Owner gates

| Gate | Needed before | What |
| --- | --- | --- |
| G0 | P1.1a and every admin backend step from Phase 1 on (Phase 0 can run before it) | **Done:** `claude/trusting-thompson-3vv2sw` (admin UI overhaul, holds `services/admin/src/constants.rs`) merged into `main` |
| G1 | Phase 1 | Accept the tiered routing ADR (Proposed to Accepted); approve the decision-amendment PR (Phase 0) |
| G2 | P2.3 | TypeSafe or Cloudflare (or OpenRouter) access and keys for tests; choose the first decider provider |
| G3 | none | removed: local classifier dropped |
| G4 | hosted decider on | Recorded zero-retention agreement with the hosted decider's provider; privacy notice wording |
| G5 | P2.17 | Self-hosted decider host (OpenJev or Clef), licence (OpenJev weights are CC BY-NC 4.0, so commercial use needs a commercial licence; Clef and Clef-flash: check licence), network route |
| G6 | none | removed: local classifier dropped |
| G7 | Phase 3 go-live | Shadow results meet the bar (under 5% frontier-to-fast misses, cheaper than always-`standard`); owner flips `chat_auto.mode` to live and approves Auto as default |
| G8 | Phase 4 | **Done:** Egress proxy software and licence; new container; compose and network changes |
| G9 | Phase 5A (P5.3 on) | **Done:** **Decided 2026-11-24** (the ADR is still open): Ed25519 with `ring` (already in `Cargo.lock`, no new crate; fallback `ed25519-dalek` 3.0 is a new crate, so the owner's call); `Approval` and `ToolAction` stay in `tetera-proto` with no crypto, sign and verify live in `tetera-service` behind a new optional `approval` feature (ADR 0036 amendment; a separate crate only if the Phase 9 executor needs it); new containers `mcp-gateway` and `searxng`, `searxng` being the unmodified upstream image (AGPL-3.0 as a separate unmodified container, the reading is backed by a release check, not counsel; decided 2026-11-25). Open: the owner accepts the MCP gateway ADR |
| G10 | Phase 9 (deferrable) | Executor host and hardware; new image |
| G11 | Phase 10 (deferrable) | Owner promotes each script; go-live bar met |
| G12 | Phase 8 | **Done:** same as G0; Phase 8 may start any time after it |
| G13 | P5A.2 | **Done:** **Decided 2026-11-24:** no third-party gateway; own Rust front with native `search` and `fetch`; `rmcp` (the Rust MCP client) only at G16, agentgateway the runner-up as a later upstream behind the same front. The P5A.1 spike is not needed |
| G14 | P5A.14 | **Done:** **Decided 2026-11-24:** engines duckduckgo, brave, mojeek and wikipedia, no Google or Bing; the egress hosts are derived by running the pinned image against the egress proxy in log-only mode, not guessed. Host list approved 2026-11-25: api.mwmbl.org, html.duckduckgo.com, search.brave.com, search.yahoo.com (engines as shipped: duckduckgo, brave, yahoo, mwmbl; mojeek is inactive upstream and wikipedia needs a contact URL) |
| G15 | P5A.15 | **Done:** **Decided 2026-11-24:** the egress proxy is authoritative for private-range blocking; the MCP front enforces provenance, the query-data rule, content types and per-hop audit; `fetch` has its own egress source. robots.txt is not read for user-initiated searches (decided 2026-11-25) |
| G16 | each later MCP server (P5A.16 on) | **Decided 2026-11-24:** the 10-point approval checklist (in [mcp-gateway.md](../_archive/mcp-gateway.md#g16-checklist-for-each-further-mcp-server)) is the policy for approving each further MCP server, its credentials and its egress destination, one gate per destination |

## Assumptions to confirm (the design is silent)

- **A1** A chat with a named model records role `chat.manual`.
- **A2** The decider's "short summary of recent turns" is the last 3 turns cut to a fixed length by code, no model call.
- **A3** The decider's tier answer is a score over three levels; score = answer / 2.
- **A4** Price bands for tier suggestion are named constants in `constants.rs`, added in P1.1b and used by P1.9 (`suggest_tier()`); the owner confirms them in the PR.
- **A5** The user ceiling is global in `chat_auto.user_ceiling`, with an optional per-user override pushed by the admin.
- **A6** The server holds a conversation's current tier and sends `tier` plus `tier_user_set`; the gateway is stateless about conversations.
- **A7** An `unsafe` answer at or above `unsafe_block` refuses the chat with a new `ErrorCode` (`request_blocked`, 403) and a plain message.
- **A8** In-tier fallback applies to routed calls (Auto, role, tier); a named model keeps today's same-provider retries.
- **A9** Budget alerts become 75% and 90%; the 100% "budget reached" alert stays.
- **A10** Each provider's System One request and response shapes come from its reference, captured as fixtures in P2.3 and P2.3b.
- **A11** The design and this plan live in `docs/plans/` as `design.md` and `plan.md`, with one file per phase beside them.
- **A12** The MCP gateway's component name is `mcp-gateway` unless the MCP gateway ADR picks a less confusable one (ADR 0021 rule 4); its API prefix is chosen in the MCP gateway ADR and every step uses the ADR's names.
- **A13** An invalid plan is sent back to the planner once with the validation error codes (never tool output); a second invalid plan stops the task with a plain message. A `schema` check applies to the step's final JSON output.
