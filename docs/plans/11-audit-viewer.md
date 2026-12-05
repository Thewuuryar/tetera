---
status: accepted
---
# 11. Audit viewer
Goal: let the owner open one conversation from the sealed audit records and read, in order, who said what, what `model-gateway` did to it, what the provider received and returned, and what the user saw.
Branch: agent/audit-viewer
Base: agent/admin-routing-ui
Previous: [10. Admin routing UI](10-admin-routing-ui.md) · Next: [12. MCP server registry](12-mcp-servers.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `11-audit-viewer.md` ("Plan: conversation view for sealed audit records"): AV0.1, AV0.2, AV1.1 to AV1.3 and AV2.1 to AV2.4. AV0.2, AV2.1, AV2.2 and AV2.3 were ticked and are under "Done before the rewrite". They are built on HEAD: `SpanKind::Step => "step"` in `crates/tetera-proto/src/audit.rs` (line 39) and audit migration v7 in `crates/tetera-audit/src/lib.rs` (the `step` kind in the CHECK); the `prompt` payload in `services/server/src/generation.rs` (line 1288, test `the_new_message_is_sealed_as_the_prompt_when_the_history_is_cut`); `provider_request` in `services/model-gateway/src/lib.rs` (line 840, test `the_provider_request_is_sealed_on_the_attempt_and_a_step_under_it_is_stored_and_chained`); ADR 0010's 2026-11-24 line records the owner's acceptance of the step amendment.
- **Summary.** The owner wants to open a conversation and read everything in it: who sent each message (by name), the prompt as typed, what `model-gateway` did (PII redaction, canaries, routing), what the provider received and returned, what the user saw, and the metrics (tokens, cached tokens, timings, stop reason, cost). Today the sealed view opens one span at a time (`GET /api/admin/v1/audit/payloads/{span_id}`). The grouping data is already stored unsealed: turn spans carry `user_id`, `client_id`, and `space_id` and `conversation_id` in their attributes; every span of one reply shares a trace id; attempts and gate checks point to their parent turn. The admin already has `audit_traces` and `audit_trace`. Missing: a conversation filter and grouping, one unseal action per conversation, and the cost summed over every turn.
- **Decisions (owner, from the old plan).**
  - Sealing stays as it is ([ADR 0011](../adr/0011-sealed-content-access.md)). Plaintext behind an admin gate is that ADR's rejected alternative and is not reopened. Sealing protects confidentiality only; integrity comes from the append-only links, the hash chain and the admin's chain check, which this plan does not change.
  - Unseal one conversation as one action, built on the existing trace view. The conversations list needs no unseal. User names are matched from the `users` table in `admin.db` when the page is shown, so names never enter the audit store.
  - Cost is summed over every turn in a trace (`audit_trace` today takes it from the first turn only), because quick search and research put several model calls in one reply.
  - The open route checks the unseal session, writes the per-span access rows (`record_audit_access`) before returning any content, and loops the existing per-span payload route's logic. The auditor gets no new batch route.
  - One conversation per action; nothing is cached on disk; responses carry `Cache-Control: no-store`; admin API keys still cannot open sealed content.
  - A conversation is a natural boundary, so ADR 0011's "no bulk export" gains one exception: opening one conversation in one action.
  - Step records (`step` span kind, written by `model-gateway` only, a child of an attempt; the server opens only `gate` spans, `may_start` in `services/auditor/src/lib.rs`) are built. Later plans add their own steps (`redact`, `canary`, `route`, `restore`) with attributes that hold decisions and counts, never values.
  - Payload roles: `prompt` (server: only the new user message as typed; `request` is cut at 256 KiB from its end and a long history can lose the newest message), `request` (server: the request as typed, before redaction, with the history), `provider_request` (model-gateway: what the provider received, sealed on the attempt span), `reply` (server: what the user saw).
- **What the view shows.** Header: user name · space · client · first and last time · turns · tokens in, out and cached · cost · flags (refusals, retries, truncation). One row per turn: #, time, prompt (as typed), gateway (PII, canary, route, retries), model, reply, in / out / cached, TTFT, total, stop, status. Expanding a row shows the gate checks; web searches and fetches (tool spans from the MCP front: query, full URL, status, size); research or judge model calls with their role; each attempt with HTTP status and retry reason; each step in order with its attributes; `prompt` next to `provider_request` with redacted spans highlighted; `reply`; the routing decision. Refused turns appear in place with their gate and reason. Records from before the step spans show the old `request` payload and no steps.
- **Phases.** 0: ADR amendments (steps 1 and 2). 1: conversation filter, list, opening, page (steps 3 to 11). 2: steps and side-by-side payloads in the page (step 12; the record side is built).
- **Owner gate.** Nothing here is decided until the owner accepts the amendment in step 1 (ADR 0001 rule 14: a decision amendment is approved in the PR). The amendment to ADR 0010, 0051 and 0052 (AV0.2) is already accepted.
- **ADR 0040 and the logging style.** They ride in step 1 (three files, one concern: the rules the later steps follow). The step-attribute rules the old plan listed for `docs/style/logging-and-audit.md` are covered by the existing "Metadata only" and "The audit trace" sections plus the one line step 1 adds.
- **No migration.** The `conversation_id` filter reads `json_extract` on the turn attributes; `admin.db` already has `audit_access` (v5). There is no CI gate for a migration; steps 6 and 9 are the audit-path gates around the route that writes access rows and alerts.
- **Cross-plan links.** [Context checks and canaries](_archive/canaries.md) and [PII detection and redaction](_archive/pii-redaction.md) add the gateway steps this view shows; [tiered routing](_reference/tiered-routing.md) adds the routing decision record. The view must show whatever `step` spans exist; it does not wait for those plans.
- **Conventions.**
  - New admin UI is built with `ui.el` or the macros of `services/admin/src/ui/templates/components.html` (plan 03), never `document.createElement` or `innerHTML`. Text goes in with `textContent`. Tokens come from `tokens.css`; `scripts/check-ui-tokens.sh` and `scripts/check-constants.sh` must pass.
  - Line numbers and counts here were found on HEAD (`225f45b`); re-find them at the step.
  - Commit scopes are `admin`, `auditor`, `ui` and `docs` (see `CONTRIBUTING.md`). An example of an Audit page: `audit_sealed.html` with its `page!` line and `PAGES` entry in `services/admin/src/pages.rs`.
  - Sealed content never goes in logs or error text. The admin writes each action to the auditor and refuses it if the record cannot be appended (AGENTS.md hard rules).
  - Tests (cargo, `npm test`, the browser test, visual) run on CI at the plan's end. Each step's Done when checks what runs here.

### Risks
- **Bigger single disclosure:** opening a conversation decrypts more at once than one item. Mitigated by the access rows written first, the single alert, and no caching.
- **Records from before the step spans:** they have the whole history in `request` and no `prompt`; the view shows them without steps and without the new-message split.
- **Hash chain:** new kinds and roles change what is stored, not how the chain is computed; old records keep verifying (AV2.1 test, built).
- **Alert wording:** the alerter's alerts are a fixed kind plus typed fields ([ADR 0055](../adr/0055-alerter.md)), so "opened Sam's conversation of 21 Nov, 6 turns" cannot be sent; names must not enter the audit store anyway. Step 8 reuses the `unsealed` kind.

## Steps

- [ ] 1. Amend ADR 0011: open a conversation as one action (AV0.1)
  Files:
    - Modify: `docs/adr/0011-sealed-content-access.md` (rule 13 "Export" and ## Amendments)
    - Modify: `docs/adr/0040-admin.md` (## Amendments)
    - Modify: `docs/style/logging-and-audit.md` ("The audit trace" bullet on content)
  Change: ADR 0011 gets one line in `## Amendments`, in the form of the line in [0054](../adr/0054-model-gateway.md): `- <commit date> (proposed, not yet accepted by the owner): opening one conversation in one action is the one exception to "no bulk export" (rule 13). Rules: (1) one conversation per action, chosen by its id; (2) it needs the same open session and key as one item, and admin API keys still cannot do it; (3) each span of it is written to the access history before any content is returned, and one admin-action record per open goes to the auditor; the open is refused if either cannot be written; (4) nothing is kept on disk and responses are `no-store`; (5) the page clears on seal or timeout. Plan [11](../plans/11-audit-viewer.md), AV0.1.` The body's rule 13 is not changed until the owner accepts. ADR 0040 gets a line in the same "(proposed, ...)" form: the Audit group gains one page (`audit/conversations`) and two read routes (`GET /api/admin/v1/audit/conversations`, `GET /api/admin/v1/audit/conversations/{id}/content`). `docs/style/logging-and-audit.md` gets one sentence under "Content is sealed": step attributes hold decisions and counts, never values, and a conversation opens only through the session. First run `grep -n -i 'proposed' docs/adr/0011-sealed-content-access.md` (no hit on HEAD, so the marking is new here).
  Commit: `docs(adr): amend 0011: open a conversation as one action`
  Done when: `scripts/check-docs.sh && grep -q 'one conversation in one action' docs/adr/0011-sealed-content-access.md && grep -q '/audit/conversations' docs/adr/0040-admin.md && grep -q 'decisions and counts' docs/style/logging-and-audit.md` exits 0.
  Risk: a decision amendment: the owner approves it in the PR ([ADR 0001](../adr/0001-decision-records-and-change-rules.md) rule 14), so the agent must not write the amendment without "proposed". The agent never accepts an ADR.
  Escalate if: the owner does not accept the exception (the plan stops here), or ADR 0011 gained an amendment line about conversations since HEAD (merge by hand and ASK USER).

- [ ] 2. Gate: owner accepts the ADR 0011 amendment
  Files: none
  Change: none; check only. Ask the owner if the check fails.
  Commit: none (the tick goes in the next step's commit)
  Done when: `grep -q 'one conversation in one action' docs/adr/0011-sealed-content-access.md && ! grep -i 'proposed' docs/adr/0011-sealed-content-access.md | grep -qi 'conversation' && ! grep -i 'proposed' docs/adr/0040-admin.md | grep -qi 'conversation'` exits 0 (the owner removes "(proposed, not yet accepted by the owner)" from the two lines when accepting, as in [0054](../adr/0054-model-gateway.md)'s convention). If that marking is not how the owner accepts here, "the owner confirms in chat" is the check.
  Risk: none. The check relies on the "proposed" marking convention; it passes too if the owner rewords the line and drops the word "conversation", so confirm the line still holds the rules.
  Escalate if: the check fails: stop and ASK USER.

- [ ] 3. Filter traces by conversation in the store and the auditor (AV1.1a)
  Files:
    - Modify: `crates/tetera-audit/src/lib.rs` (`TraceFilter`, `list_traces`: a `conversation_id` filter on the turn's attributes, and `conversation_id` in each row)
    - Modify: `services/auditor/src/lib.rs` (`TracesQuery`, `traces`: pass the filter)
    - Modify: `docs/openapi/audit.v1.yaml` (the traces route: a conversation_id query parameter and the row field)
    - Test: `crates/tetera-audit/src/tests.rs`
  Change: `TraceFilter` gains `conversation_id: Option<String>`; the query adds `AND (?5 IS NULL OR json_extract(t.attrs_json, '$.conversation_id') = ?5)` and returns `json_extract(t.attrs_json, '$.conversation_id')` as `conversation_id`. The filter reads metadata only; `payloads` stays untouched. The auditor and its spec list the same parameter. New test `traces_can_be_filtered_by_conversation`: two conversations, the filter returns one conversation's traces, newest first.
  Commit: `feat(auditor): filter traces by conversation`
  Done when: `git grep -n 'fn traces_can_be_filtered_by_conversation' -- crates/tetera-audit/src/tests.rs && [ "$(git grep -l 'conversation_id' -- crates/tetera-audit/src/lib.rs services/auditor/src/lib.rs docs/openapi/audit.v1.yaml | wc -l)" -eq 3 ] && scripts/check-docs.sh` exits 0. CI runs `cargo test -p tetera-audit -p tetera-auditor` at the plan's end.
  Risk: the hash chain and sealing are untouched. The auditor's OpenAPI test compares routes and parameters to the file, so the spec edit goes in the same commit. Re-find `list_traces` (HEAD: line 392).
  Escalate if: `list_traces` has moved off the `spans` table, or a query parameter would need a migration or index: ASK USER.

- [ ] 4. Pass the conversation filter through the admin (AV1.1b)
  Files:
    - Modify: `services/admin/src/admin_api.rs` (`AUDIT_QUERY_KEYS`: add `conversation_id`)
    - Modify: `docs/openapi/admin.v1.yaml` (the traces route: the conversation_id query parameter)
    - Test: `services/admin/tests/audit_reads.rs`
  Change: `AUDIT_QUERY_KEYS` (HEAD: `[&str; 5]`, line 826) becomes a six-key list with `conversation_id`; `audit_read` already forwards only the whitelisted keys. The spec documents the parameter. New test `a_conversation_filter_reaches_the_auditor`: the stub auditor sees the query string with `conversation_id`.
  Commit: `feat(admin): filter traces by conversation`
  Done when: `git grep -n 'fn a_conversation_filter_reaches_the_auditor' -- services/admin/tests/audit_reads.rs && git grep -n '"conversation_id"' -- services/admin/src/admin_api.rs && git grep -n 'conversation_id' -- docs/openapi/admin.v1.yaml && scripts/check-docs.sh && scripts/check-constants.sh` exits 0.
  Risk: the id comes from a query string and goes into the auditor's URL; the existing `query_pairs_mut` encodes it. The `drift.rs` and `openapi.rs` tests of the admin run on CI.
  Escalate if: `AUDIT_QUERY_KEYS` has changed shape since HEAD, or the check-constants baseline lists `admin_api.rs` literals that this change would shift (`scripts/constants-baseline.txt` line 28): ASK USER.

- [ ] 5. List conversations and sum cost over every turn (AV1.2a)
  Files:
    - Modify: `services/admin/src/audit_read.rs` (`group_conversations`, a per-turn cost sum)
    - Modify: `services/admin/src/admin_api.rs` (new `audit_conversations` handler; `audit_trace` sums cost over every turn)
    - Modify: `services/admin/src/lib.rs` (the conversations list route)
    - Modify: `docs/openapi/admin.v1.yaml` (the conversations list route, operationId listAuditConversations)
    - Test: `services/admin/tests/audit_reads.rs`
  Change: `audit_conversations` reads traces through `audit_read` (the existing whitelist, newest first), groups rows by `conversation_id` (rows without one are left out), and returns per conversation: `conversation_id`, `user_id` and `user_name` (from `SELECT id, name FROM users`, joined here; the name is never sent to the auditor), `space_id` and `client_id`, `first_at` and `last_at`, `turns`, `models`, `tokens_in`, `tokens_out`, `tokens_cached`, `cost` and `flags` (refusals, retries, truncation). `audit_trace` (HEAD: line 886) prices every `turn` span by the provider of its own last attempt and sums the known costs, instead of using only the first turn; `cost` stays null when any turn's price is unknown. The route is a session or key read of metadata only, like `/audit/traces`. New tests `the_conversation_list_groups_traces_with_user_names` and `a_trace_with_two_turns_shows_the_summed_cost`.
  Commit: `feat(admin): conversation list and summed trace cost`
  Done when: `git grep -n 'fn the_conversation_list_groups_traces_with_user_names\|fn a_trace_with_two_turns_shows_the_summed_cost' -- services/admin/tests/audit_reads.rs | wc -l` prints 2, `git grep -n '/audit/conversations' -- services/admin/src/lib.rs docs/openapi/admin.v1.yaml` hits both files, and `scripts/check-docs.sh && scripts/check-constants.sh` exits 0.
  Risk: the trace list is capped (`MAX_TRACE_LIMIT`, 200), so a list shows the newest conversations only; do not raise the cap here. A route added to `lib.rs` must be in the spec (`services/admin/tests/openapi.rs` compares them on CI).
  Escalate if: `audit_trace` is used by another page that expects the first-turn cost: ASK USER.

- [ ] 6. CI gate before the open-conversation route
  Files: none
  Change: `git push -u origin agent/audit-viewer`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 7. Open one conversation in one action (AV1.2b)
  Files:
    - Modify: `services/admin/src/admin_api/sealed.rs` (new `view_audit_conversation`; the span-opening code of `view_audit_payloads` becomes a helper both use)
    - Modify: `services/admin/src/lib.rs` (the conversation content route)
    - Modify: `services/admin/src/actions.rs` (`classify`: `("GET", "/audit/conversations/{id}/content") => ("sealed_content", "view_conversation")`)
    - Modify: `docs/openapi/admin.v1.yaml` (`operationId: viewAuditConversation`, session only, `403` without a session)
    - Test: `services/admin/tests/sealed_session.rs`, `services/admin/tests/actions.rs` (add the path to the recorded reads), `services/admin/tests/openapi.rs` (add it to `want_session_only`)
  Change: the handler checks the id characters as `view_audit_payloads` does, then the session (`sealed.touch`: without one, `403` with the same message). It reads the conversation's traces (`conversation_id` filter, step 4) and each trace's spans, and for each span with sealed payloads writes the `record_audit_access` row first and only then returns text; if any access row cannot be written, or the auditor cannot be reached, it returns nothing (`503`). It returns the nested timeline (traces, spans, payloads by role) with `Cache-Control: no-store`. It never returns more than one conversation. Because it is a read that sealed content leaves through, `actions::classify` records it as `sealed_content`/`view_conversation`, so the admin refuses it when its record cannot be appended. A key cannot call it (`adminSession` only, like `/audit/payloads/{span_id}`). New test `opening_a_conversation_needs_a_session_and_writes_access_rows_first`: no session gives `403`; with one the timeline comes back in order; the access rows exist; a failing access write refuses the open.
  Commit: `feat(admin): open a conversation as one action`
  Done when: `git grep -n 'fn opening_a_conversation_needs_a_session_and_writes_access_rows_first' -- services/admin/tests/sealed_session.rs && git grep -n 'view_conversation' -- services/admin/src/actions.rs && git grep -n 'viewAuditConversation' -- docs/openapi/admin.v1.yaml && scripts/check-docs.sh && scripts/check-constants.sh` exits 0.
  Risk: audit path and sealed content: no content in logs or error text, no caching, and no key reaches the browser. The two edited tests (`actions.rs`, `openapi.rs`) change because the contract adds a route; say so in the commit body.
  Escalate if: the access rows cannot be written before the content is returned without holding the `db` lock across the auditor call (a deadlock risk), or the auditor needs a batch route (out of scope): ASK USER.

- [ ] 8. Send one alert for each conversation opened (AV1.2c)
  Files:
    - Modify: `services/auditor/src/rules.rs` (`fed`: the `("sealed_content", "view_conversation")` arm and its test)
  Change: an `AdminDone` record with category `sealed_content` and action `view_conversation` says `Kind::Unsealed` with no fields, as the `unseal` arm at line 157 does. The alert says only that sealed content was opened ([alert kinds](../reference/audit/alert-kinds.md)); it has no name or count, because the alerter's fields are typed and names stay out of the audit store. The test `an_unseal_is_an_alert_and_nothing_else_the_admin_does_with_sealed_content_is` (line 402) is edited: `view_conversation` is now an alert, `seal` and `view` still are not.
  Commit: `feat(auditor): alert when a conversation is opened`
  Done when: `git grep -n 'view_conversation' -- services/auditor/src/rules.rs | wc -l` prints at least 2 (the arm and the test) and `scripts/check-docs.sh` exits 0.
  Risk: the `unsealed` alert has a dedupe key by kind; two opens close together may collapse into one alert. A loosened test is a changed contract: the commit body says so ([AGENTS.md](../../AGENTS.md)).
  Escalate if: the owner wants the user's name or the turn count in the alert: that needs a new alert kind and typed fields in `crates/tetera-proto/src/alerter.rs` and ADR 0055, so ASK USER.

- [ ] 9. CI gate after the open-conversation route
  Files: none
  Change: `git push -u origin agent/audit-viewer`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 10. Conversations page: the list (AV1.3a)
  Files:
    - Create: `services/admin/src/ui/templates/audit_conversations.html` (from `audit_sealed.html`: `{% extends "base.html" %}`)
    - Modify: `services/admin/src/pages.rs` (a page! line for AuditConversations and a PAGES entry in Group::Audit; the test list at line 394 that says which pages load audit.js)
    - Modify: `services/admin/src/ui/audit.js` (`registerTab` for the page; the list, built with `ui.el`, text with `textContent`)
    - Test: `tests/e2e/admin.test.js` (the menu and tabs list at line 2733 gains the conversations slug; one new `step` for the list)
  Change: the page lists conversations from `GET /api/admin/v1/audit/conversations` (user name, space, client, first and last time, turns, models, tokens, cost, flags) and needs no session. A row's "Open" button is disabled here; step 11 wires it. The page's name, lede and icon follow the other Audit pages; the tab bar lists it after Routing. The new step is named `audit conversations: the list shows the seeded conversations with user names and summed cost`.
  Commit: `feat(ui): conversation list page`
  Done when: `git grep -n --untracked 'audit conversations: the list shows' -- tests/e2e/admin.test.js && git grep -n --untracked '"audit/conversations"' -- services/admin/src/pages.rs && [ -f services/admin/src/ui/templates/audit_conversations.html ] && scripts/check-ui-tokens.sh && scripts/check-constants.sh && scripts/check-docs.sh` exits 0. The browser test and the visual tests (`PAGE_SLUGS` comes from `/admin/constants.json`, so a visual baseline for the new page is needed) run on CI.
  Risk: `pages.rs` has page tests (one header and one title per page, the help button against `reference::page_topic`, the scripts each page loads); read them before adding the page. A page with no reference topic has no help button. The new page makes the Audit menu five long, which `tests/e2e/admin.test.js` says in its test name ("the four Audit pages"): change that name and the slug list together. Literals in the template go in `services/admin/tests/drift.rs`'s allowlist only if they are not limits.
  Escalate if: the page needs a new static file (`caddy_apply.rs` lists the served scripts) or a reference page: ASK USER.

- [ ] 11. Conversations page: open and read one conversation (AV1.3b)
  Files:
    - Modify: `services/admin/src/ui/audit.js` (open, the timeline table with expandable rows, clear on seal or timeout)
    - Modify: `services/admin/src/ui/templates/audit_conversations.html` (the unseal prompt and the timeline container)
    - Modify: `services/admin/src/ui/style.css` (the timeline, with tokens)
    - Test: `tests/e2e/admin.test.js`
  Change: "Open" calls `GET /api/admin/v1/audit/conversations/{id}/content`. With no session the page shows the Sealed access unseal form's link instead of fetching. The result is a header (user name, space, client, times, turns, tokens in, out and cached, cost, flags) and the table of "What the view shows": one row per turn, expandable to its gate checks, attempts (HTTP status, retry reason), tool spans and sealed payloads (`prompt`, `reply`). The page uses the existing `session` object and clears every opened text on seal, timeout or sign-out (as the Sealed access page does with `closeSession`). Nothing is stored in `localStorage`. The new step is named `audit conversations: opening a seeded conversation shows its turns in order and Seal clears them`.
  Commit: `feat(ui): conversation view`
  Done when: `git grep -n 'audit conversations: opening a seeded conversation' -- tests/e2e/admin.test.js && scripts/check-ui-tokens.sh && scripts/check-constants.sh && scripts/check-docs.sh` exits 0. The browser test runs on CI.
  Risk: the opened text is the most sensitive thing on any page: `textContent` only, no `innerHTML`, no logging to the console, and it must be gone from the DOM after Seal. A long reply must not freeze the page; cap what a row shows and expand on click.
  Escalate if: the response is larger than the page can hold in memory (several MiB) and needs paging: ASK USER, because the route returns one conversation in one action.

- [ ] 12. Show steps and side-by-side payloads (AV2.4)
  Files:
    - Modify: `services/admin/src/ui/audit.js` (steps in order under each attempt; `prompt` beside `provider_request`; redacted spans marked)
    - Modify: `services/admin/src/ui/templates/audit_conversations.html` (the two-column container)
    - Modify: `services/admin/src/ui/style.css` (the two columns and the mark, with tokens)
    - Test: `tests/e2e/admin.test.js`
  Change: an expanded row also lists each `step` span (name and unsealed attributes: counts and decisions, for example `redact` `{counts: {EMAIL: 1}}`, `canary`, `route`, `restore`), and shows `prompt` next to `provider_request` in two columns, with redacted spans (the pseudonyms the gateway wrote, `⟦…⟧` per `services/model-gateway/src/pii.rs` once plan PII ships) marked. Records without steps or without `prompt` (written before step spans) show the old `request` payload and say so. The new step is named `audit conversations: an expanded turn shows its steps and the prompt beside the provider request`.
  Commit: `feat(ui): show steps and side-by-side payloads`
  Done when: `git grep -n 'audit conversations: an expanded turn shows its steps' -- tests/e2e/admin.test.js && scripts/check-ui-tokens.sh && scripts/check-constants.sh && scripts/check-docs.sh` exits 0. The browser test runs on CI.
  Risk: step attributes are unsealed metadata; never render a step attribute as HTML. The redaction mark must not guess: it marks only the spans the gateway's `redact` step lists, and shows plain text where nothing is listed.
  Escalate if: `provider_request` holds the pseudonym format of no shipped plan (so there is nothing to mark): show the two payloads without marks and ASK USER.

## Done before the rewrite

- [x] **AV0.2** `docs(adr): amend 0010, 0051 and 0052: step spans and payload roles` · sonnet · runs in track 1 (W0), before AV0.1; no longer after it
  Accept: `step` is a span kind written by `model-gateway` only; the payload roles are listed with their writers; `docs/reference/audit/model-calls.md` matches.
- [x] **AV2.1** `feat(audit): add the step span kind` · sonnet
  Files: `crates/tetera-proto/src/audit.rs`, `crates/tetera-audit/src/lib.rs` (rebuild the spans table with the new kind check, as the v5 migration did, because the CHECK can't be altered in place), `services/auditor/src/lib.rs` (`may_start`: `model-gateway` may open steps under its attempts; the server still opens only `gate` spans).
  Runs in track 1, stage W1.
  Accept: old records verify unchanged; a step under an attempt is stored and chained.
- [x] **AV2.2** `feat(server): seal the new message as the prompt payload` · haiku · after AV2.1 · runs in track 1, stage W1
  Files: `services/server/src/generation.rs`.
  Do: seal a `prompt` payload with just the new message, next to `request`, which stays as it is (it holds the pre-redaction text). `prompt` is needed because the 256 KiB front cut on `request` can drop the newest message.
  Accept: a test with a history over 256 KiB still has the new message in `prompt`.
- [x] **AV2.3** `feat(model-gateway): seal provider_request on the attempt` · sonnet · after AV2.1 · runs in track 1, stage W1
  Files: `services/model-gateway/src/lib.rs`.
  Do: seal `provider_request` on the attempt span, where the gateway already seals payloads. Later tracks add their own `step` spans (`route`, `redact`, `canary`, `restore`) when they ship.
  Accept: a step span under an attempt is stored and chained; `provider_request` decrypts in the sealed view; a test greps step attributes for a planted value and finds nothing.

## Out of scope

- Not planned (park): per-user audit keys (one key per user, wrapped to the master key); search inside a session; decrypting in the browser with a passkey; cache-write token counts (owner decision, 2026-11-23).
- Storing content in plaintext: [ADR 0011](../adr/0011-sealed-content-access.md) rejects it.
- A new auditor batch route: the admin loops the per-span logic.
- Any change to how the hash chain is computed.
- `.github/`.
