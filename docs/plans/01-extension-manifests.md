---
status: accepted
---
# 01. Search providers and extension manifests
Goal: finish ADR 0059 (remove the Rust-side CPA code, add admin-managed search providers with ordered fallback) and then build the search and fetch manifests, the manifest-driven approval path and the setup gaps endpoint.
Branch: agent/extension-manifests
Base: agent/plans-sequence
Previous: [00. Plans in run order](00-plans-sequence.md) · Next: [02. Constants in one place](02-constants.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `01-extension-manifests.md` (S2 steps E4.2, E4.3, E2.1, E2.2, branch `refactor/extension-foundations`), and every Decision bullet of [ADR 0059](../adr/0059-external-cpa-searxng.md) that is not built on `origin/main` (checked 2026-12-05).
- **Built (do not redo):** the `cpa`, `searxng` compose services, their networks and volumes, the `tetera-cpa` and `tetera-searxng` Dockerfile stages, `docker/searxng/`, the CI jobs and the CVE ignores (PRs #177 to #180); tool toggles (`tool:<name>` rows, `tools_config` in `services/admin/src/mcp.rs`, the upgrade migration in `services/admin/src/db.rs`, and the `tools` map in `McpConfig`); `CPA_EGRESS_HOSTS` is already gone. ADR 0037 and ADR 0042 are already stubs `Superseded by 0059`, so no ADR step is needed.
- **Not built (this plan builds it):**
  - Rust-side CPA removal: the `services/cpa-supervisor` crate and its workspace member, the `Dockerfile` COPY line, `services/admin/src/cpa.rs` and the `/cpa` routes, the `CpaLink`, `cpa.age` in the backup and restore, the CPA service card and its restart, the "Claude and ChatGPT accounts" section, the `managed` provider column and `managed_key`, `no_proxy("cpa")` in `services/model-gateway/src/llm.rs`, and the `cpa` egress approval and rows. `TETERA_CPA_PROXY_URL` is read only in `cpa.rs`; it goes with the file. `cpa_proxy_enabled` does not exist in the code.
  - SearXNG Rust remains: `SEARXNG_EGRESS_HOSTS` and `SEARXNG_ENGINES` in `services/admin/src/constants.rs`, their use in `services/admin/src/egress_link.rs`, and `TETERA_SEARXNG_ADDR` with the single-backend `search` in `services/mcp-gateway/src/search.rs`.
  - New: `SearchKind`, the `search_providers` table and its admin routes and page, ordered fallback in the front, `search_max_provider_calls`, the provider-call count reported to the model-gateway, egress built from manifests (`any_public`, `from = "configured_urls"`), egress approvals for source `mcp-tools`.
- **Rules from ADR 0059 that every step keeps:** a search provider URL is `http` or `https` with no user-info, query or fragment; the closed `SearchKind` list has SearXNG as its only kind; one adapter per kind; no plugin system. The front builds the request URL from the saved URL plus the adapter's path, takes no URL from a model, follows no redirect and reads a bounded body. A query never appears in a URL or a log. A public host needs no approval; a private one needs an egress approval for source `mcp-tools`. `search_max_provider_calls` is 1 to `MAX_SEARCH_PROVIDERS` (5), default `MAX_SEARCH_PROVIDERS - 4` (1). The first provider with at least one result wins; the front moves on after an error, a timeout or an empty answer. Provider calls count toward the per-turn and per-hour query limits after the search.
- **Names chosen by analogy (not in ADR 0059; the owner may rename at plan start)** (each was checked against HEAD; step 1 asks the owner to confirm):
  - Table `search_providers` (`id`, `name`, `kind`, `url`, `position`, `created_at`); order is `position`, set through PUT, as for `catalog_models.position` and the provider order (there is no reorder route for providers).
  - Routes `GET/POST /api/admin/v1/search/providers` and `PUT/DELETE /api/admin/v1/search/providers/{id}`, as `/providers` and `/providers/{id}` in `services/admin/src/lib.rs`. No `/test` route (providers have one; the ADR does not ask for it).
  - Audit rows in `services/admin/src/actions.rs`: `("search", "provider_add")`, `("search", "provider_update")`, `("search", "provider_remove")`, as `("egress", "approval_add")`.
  - Enum `SearchKind` with one variant `SearxNg`, serialized `searxng`, and struct `SearchProviderConfig { kind, url }` in `crates/tetera-proto/src/mcp.rs`, next to the search limits there, as `ProviderKind` in `crates/tetera-proto/src/gateway.rs`.
  - Constants `MAX_SEARCH_PROVIDERS`, `MIN_SEARCH_MAX_PROVIDER_CALLS`, `DEFAULT_SEARCH_MAX_PROVIDER_CALLS`, `MAX_SEARCH_MAX_PROVIDER_CALLS` in `crates/tetera-proto/src/mcp.rs`, as `MIN_SEARCH_RESULTS`, `DEFAULT_SEARCH_RESULTS`, `MAX_SEARCH_RESULTS`; limit name `search_max_provider_calls` in the `limits.rs` table, group `mcp`.
  - `McpConfig` and the front's `Config` gain `search_providers` (in `position` order) and `search_max_provider_calls`.
  - The front's call answer gains `provider_calls` (a count) next to `result` and `untrusted`; the model-gateway gets it on `POST /approvals/quick-search/provider-calls` (body `ProviderCallsReport { generation_id, user, provider_calls }` in `crates/tetera-proto/src/approval.rs`), as `POST /approvals/quick-search`. Research tool calls are not counted: ADR 0059 names the query limits only.
  - `MAX_SEARXNG_BYTES` in `services/mcp-gateway/src/constants.rs` is renamed `MAX_SEARCH_BODY_BYTES`. The front's search client uses `TETERA_MCP_TOOLS_PROXY_URL` (already set in `compose.yaml`, unread so far), as the fetch client uses `TETERA_EGRESS_PROXY_URL`; direct when unset.
  - Manifest fields `Egress.any_public` (as `any_public` in `crates/tetera-proto/src/egress.rs`) and `Egress.from` with the one value `configured_urls` (spelled as in the ADR). The built-in manifests are `crates/tetera-proto/manifests/search.toml` and `fetch.toml`, read by `manifest::builtin()`. `hash` has no defined algorithm in E4.1 (the parser only stores it), so the built-in manifests set `hash = "builtin"`.
  - The egress origin tag for entries built from manifests is `manifest` (replacing `searxng_hosts`). Approvals for source `mcp-tools` are allowed by a new `APPROVAL_SOURCES` list next to `SOURCES` in `egress_link.rs`; `SOURCES` itself must not gain it, because it makes the admin push the source even when the proxy has no such listener.
  - Setup gaps: route `GET /api/admin/v1/setup/gaps` (session only; `GET /setup` stays the open one) in the new `services/admin/src/setup.rs`, answer `{ "gaps": [{ "key", "need", "text", "fix", "href" }] }` (the fields of `setupGapItems` in `services/admin/src/ui/app.js`).
  - If two analogues contradict, stop and ask the owner (step 1 and each Escalate if).
- **Ordering and dependencies:** the CPA code leaves first, in the order that keeps the tree compiling (dependents before `cpa.rs`); the `managed` migration comes after the last code that reads `managed`; `search_providers` comes after that. The old "after E4.1" and "after E3.2" are done (`_archive/standards.md`). E2.1 needs E4.3, so it comes last. Plan 02 (constants) runs after this plan and finds the CPA and SearXNG constants already gone.
- **Real paths (the old plan was wrong):** E4.3 names `services/model-gateway/src/call.rs`, which does not exist; the approval path is `services/model-gateway/src/approval.rs` (the MCP tool handler is `services/mcp-gateway/src/call.rs`). E2.2 names `services/admin/src/app.js`; the real file is `services/admin/src/ui/app.js` (`SETUP_GAPS`, about line 484). `services/admin/src/setup.rs` does not exist yet.
- **E2.1 arms:** the old plan lists `FeatureOn`, `Approved`, `Tested`, `ListUsable`, `PrivateOk`, `ContextLimit`, `EgressOk`, `PrivateApproval`, `Credential`, `Permission`, `Restarted`, each "added with the feature that first needs it". Today only `FeatureOn`, `Approved`, `EgressOk`, `PrivateApproval`, `Credential` and `Permission` have something to check; the others are added by the plan whose feature first needs them.
- **Conventions:** one concern per commit; never get past a failing check; a migration is appended to `MIGRATIONS` in `services/admin/src/db.rs` and never edited later, with a test next to it like the one that uses `position(|m| m.contains("CREATE TABLE backup_keys"))`; each admin route gets a row in `services/admin/src/actions.rs` and in `docs/openapi/admin.v1.yaml`, or `services/admin/tests/openapi.rs` and `services/admin/tests/actions.rs` fail. The admin site writes text with `textContent`. CI runs on GitHub only; locally only `scripts/check-docs.sh`, `scripts/check-constants.sh` and the plan lint run.
- **Owner-only:** `.github/workflows/ci.yml` (line 207 still builds `-p tetera-cpa-supervisor`) cannot be edited here: step 2 is a gate.

## Steps
- [ ] 1. Gate G1: the owner confirms the names chosen by analogy
  Files: none
  Change: none; check only. The owner reads the list under "Names chosen by analogy (not in ADR 0059; the owner may rename at plan start)" in Context and either confirms it or renames; a rename is applied to Context before step 3.
  Commit: none (the tick goes in the next step's commit)
  Done when: the owner confirms the names in chat.
  Risk: none.
  Escalate if: the owner has not confirmed: stop and ASK USER.

- [ ] 2. Gate G2: the owner removes the `cpa-supervisor` build line from CI
  Files: none
  Change: none; check only. The owner deletes the line in `.github/workflows/ci.yml` that runs `cargo build -p tetera-cpa-supervisor` (line 207 at HEAD `1657d24`), and any other mention of `cpa-supervisor` in that file.
  Commit: none (the tick goes in the next step's commit)
  Done when: `! grep -q 'cpa-supervisor' .github/workflows/ci.yml` exits 0.
  Risk: none. The agent must not edit `.github/`.
  Escalate if: the check fails: stop and ASK USER.

- [ ] 3. Delete the `cpa-supervisor` crate (ADR 0059)
  Files:
    - Delete: `services/cpa-supervisor`
    - Modify: `Cargo.toml` (workspace members, and the `unsafe_code` comment that names the supervisor's libc calls)
    - Modify: `Cargo.lock` (the `tetera-cpa-supervisor` package block)
    - Modify: `Dockerfile` (the COPY line for `services/cpa-supervisor/Cargo.toml`)
    - Modify: `scripts/constants-baseline.txt` (the `services/cpa-supervisor/src/lib.rs` line)
  Change: remove the member and the directory, the lock block by hand (no cargo here), the COPY line and the baseline line. In the `Cargo.toml` comment, say that no crate allows `unsafe_code` now, and keep the rule.
  Commit: `refactor(cpa): delete the cpa-supervisor crate`
  Done when: `test ! -d services/cpa-supervisor && ! git grep -q 'cpa-supervisor' -- Cargo.toml Cargo.lock Dockerfile scripts/constants-baseline.txt && scripts/check-constants.sh` exits 0.
  Risk: a hand-edited `Cargo.lock` that cargo would rewrite fails `--locked` on CI; the dependencies only the supervisor used (check `libc`) may need their lock entries removed too. `tests/e2e/admin.test.js` still builds the supervisor until step 4.
  Escalate if: another crate depends on `tetera-cpa-supervisor`: ASK USER.

- [ ] 4. Remove `cpa.age` from the backup bundle and the restore (ADR 0059)
  Files:
    - Modify: `services/admin/src/backup_bundle.rs` (`stage_cpa`, its call, `ADMIN_SECRET_FILES`, the header comment)
    - Modify: `services/admin/src/restore.rs` (the `cpa.age` branch, `ADMIN_SECRETS`)
    - Test: `services/admin/tests/backup_bundle.rs`
    - Test: `services/admin/tests/restore.rs`
    - Test: `tests/e2e/admin.test.js` (the supervisor stand-in near line 90, the part lists near line 2496)
  Change: new bundles have the parts `admin.age`, `server.age`, `alerter.age`, `audit.age`, and `admin-secrets` no longer lists `cpa-api.key` and `cpa-control.secret`. Restore keeps the pair `("cpa", "cpa.age")` in its not-restored list, so an old bundle still restores and says its `cpa.age` was not restored. Tests: drop the supervisor threads and markers; add a test that an old bundle with a `cpa.age` part restores and reports `cpa` under not restored.
  Commit: `refactor(admin): drop cpa.age from the backup bundle`
  Done when: `! git grep -q 'stage_cpa\|import_logins\|export_logins' -- services/admin/src` exits 0, and `git grep -q 'old_bundle_with_cpa_age' -- services/admin/tests/restore.rs` exits 0.
  Risk: an old bundle's `admin-secrets/cpa-api.key` must not make restore fail.
  Escalate if: restore refuses a bundle with a `cpa.age` part: that is a contract change, ASK USER.

- [ ] 5. Remove the CPA service card and its restart (ADR 0059)
  Files:
    - Modify: `services/admin/src/services.rs` (`cpa_state`, `restart_cpa`, the module comment)
    - Modify: `services/admin/src/constants.rs` (`SERVICES` loses `cpa`; `CPA_LOGIN_POLLS`, `CPA_LOGIN_POLL_SECS` and their JSON fields)
    - Modify: `docs/openapi/admin.v1.yaml` (the service name enum and the restart description)
    - Test: `services/admin/tests/services.rs`
    - Test: `tests/e2e/admin.test.js` (the `cpa` service row and restart button checks near lines 1149 and 1218)
  Change: `SERVICES` is `[&str; 6]`; the services answer has no `cpa` card; `POST /services/cpa/restart` is refused like any unknown name. Update the two tests.
  Commit: `refactor(admin): drop the cpa service card`
  Done when: `! git grep -q 'cpa' -- services/admin/src/services.rs docs/openapi/admin.v1.yaml services/admin/tests/services.rs` exits 0 for `services/admin/src/services.rs services/admin/tests/services.rs`; the `/cpa` paths of the OpenAPI file go in step 9.
  Risk: `scripts/check-constants.sh` compares counts per file; the removed constants lower `services/admin/src/constants.rs`, which the shrink-only baseline allows only after `--update-baseline`.
  Escalate if: a caller outside the admin names the service `cpa`: ASK USER.

- [ ] 6. Remove the managed key and the `cpa` proxy exception (ADR 0059)
  Files:
    - Modify: `services/admin/src/gateway_link.rs` (`build_config` loses its `managed` argument; the call to `managed_key`)
    - Test: `services/admin/tests/gateway.rs`
    - Modify: `services/model-gateway/src/llm.rs` (the `no_proxy("cpa")` special case and its comment)
    - Test: `services/model-gateway/tests/egress_proxy.rs`
  Change: every provider key comes from `provider_keys`; every provider call goes through the egress proxy. The test `provider_calls_use_the_proxy_and_cpa_calls_do_not` becomes `provider_calls_use_the_proxy` and drops the direct-call half.
  Commit: `refactor(gateway): no cpa special case`
  Done when: `! git grep -q 'managed_key\|no_proxy(reqwest::NoProxy' -- services/admin/src services/model-gateway/src && git grep -q 'provider_calls_use_the_proxy()' -- services/model-gateway/tests/egress_proxy.rs` exits 0.
  Risk: `services/admin/src/cpa.rs` still defines `managed_key` until step 9; this step only removes its use.
  Escalate if: a test fails because a provider at a name that does not resolve (for example `cpa`) was called direct: ASK USER.

- [ ] 7. Stop reading the `managed` column in the admin API (ADR 0059)
  Files:
    - Modify: `services/admin/src/admin_api.rs` (`ProviderRow.managed`, the managed branches in `update_provider` and `delete_provider`, the `managed_row` query)
    - Modify: `docs/openapi/admin.v1.yaml` (the `managed` property of `ProviderRow`)
    - Modify: `services/admin/src/ui/app.js` (the four uses of `managed`)
    - Test: `services/admin/tests/api.rs`
  Change: a provider row is only ever added by the admin: no `managed` field in the answer, no locked name, type, address or key, no refusal to delete. The column stays until the migration in step 12; no SQL reads it after this step.
  Commit: `refactor(admin): a provider is never managed`
  Done when: `! git grep -q 'managed' -- services/admin/src/admin_api.rs services/admin/src/ui/app.js docs/openapi/admin.v1.yaml` exits 0.
  Risk: the `SELECT` in `list_providers` reads columns by position (`r.get(12)`); renumber them with the removed column.
  Escalate if: the answer's shape change breaks the `/api/admin/v1` contract test in `services/admin/tests/openapi.rs`: fix the OpenAPI file; if the test asks for the field, ASK USER.

- [ ] 8. Remove the "Claude and ChatGPT accounts" section from the admin site (ADR 0059)
  Files:
    - Modify: `services/admin/src/ui/templates/providers.html` (the accounts section and the paste box)
    - Modify: `services/admin/src/ui/app.js` (the CPA panel, login polling, `CPA_LOGIN_POLL_SECS` use)
    - Modify: `services/admin/src/ui/style.css` (the `cpa` rules)
    - Test: `services/admin/tests/drift.rs` (the `cpa-redirect` exception)
    - Test: `tests/e2e/admin.test.js` (the CPA panel tests near lines 976 to 1053)
  Change: delete the section, its script and its styles, and the tests that drive them. In `tests/e2e/admin.test.js` keep one check that `#cpa-panel` is absent.
  Commit: `refactor(admin): drop the Claude and ChatGPT accounts section`
  Done when: `! git grep -q 'cpa' -- services/admin/src/ui services/admin/tests/drift.rs` exits 0.
  Risk: `docs/reference/settings/providers.md` still links the section until step 9; `scripts/check-docs.sh` can fail for that until then.
  Escalate if: the visual tests (`tests/visual/admin.spec.js`) name a removed id: fix them here; if a snapshot must change, ASK USER.

- [ ] 9. Delete `cpa.rs`, the `/cpa` routes and the reference text (ADR 0059)
  Files:
    - Delete: `services/admin/src/cpa.rs`
    - Delete: `services/admin/tests/cpa.rs`
    - Modify: `services/admin/src/lib.rs` (`pub mod cpa`, `CpaLogin`, the `cpa` and `cpa_logins` fields, `set_cpa`, the five routes)
    - Modify: `services/admin/src/main.rs` (the `ensure_config` block and the CPA restart watcher)
    - Modify: `services/admin/src/actions.rs` (the three CPA rows)
  Change: the admin has no `CpaLink`, no `/api/admin/v1/cpa` routes and no `TETERA_CPA_*` variable. Then, in the same commit, remove the leftovers the other steps could not: the `/cpa` paths and schemas in `docs/openapi/admin.v1.yaml`, the five `/cpa` rows in `services/admin/tests/openapi.rs`, the entry `settings/providers#claude-and-chatgpt-accounts` in `services/admin/src/reference.rs`, the section "Claude and ChatGPT accounts" and the `CLIProxyAPI` keyword in `docs/reference/settings/providers.md`, the `services/admin/src/cpa.rs` line in `scripts/constants-baseline.txt` and the `TETERA_CPA_*` lines in `tests/e2e/boot.js`.
  Commit: `refactor(admin): delete the CPA link and its routes`
  Done when: `! git grep -q -i 'cpa' -- services/admin docs/openapi docs/reference tests/e2e/boot.js scripts/constants-baseline.txt && scripts/check-docs.sh && scripts/check-constants.sh` exits 0.
  Risk: the change touches more than five files because the leftovers only make sense together; if a listed file is already clean, skip it. The migration in step 12 still names the `cpa` egress source in SQL, which is intended.
  Escalate if: a `git grep -i cpa` hit remains in a file that is not listed (other than `docs/adr`, `docs/guide.md`, `docs/plans`, and `compose.yaml` comments): ASK USER.

- [ ] 10. Add `SearchKind` and `SearchProviderConfig` to `tetera-proto` (ADR 0059)
  Files:
    - Modify: `crates/tetera-proto/src/mcp.rs` (after the search limits)
  Change: `pub enum SearchKind { SearxNg }` with `#[serde(rename_all = "lowercase")]`, `as_str()` returning `searxng`, and `ALL: [SearchKind; 1]`; `pub struct SearchProviderConfig { pub kind: SearchKind, pub url: String }`; `pub const MAX_SEARCH_PROVIDERS: usize = 5`; `pub fn valid_search_url(url: &str) -> bool` (scheme `http` or `https`, a host, no user-info, query or fragment, at most 2048 characters). Unit tests: the kind round-trips, an unknown kind is refused, `http://u:p@h`, `https://h/?q=1`, `https://h/#f` and `ftp://h` are refused, `https://search.example/base` is accepted.
  Commit: `feat(proto): SearchKind and the search provider URL rule`
  Done when: `git grep -q 'pub enum SearchKind' -- crates/tetera-proto/src/mcp.rs && git grep -q 'fn valid_search_url' -- crates/tetera-proto/src/mcp.rs` exits 0.
  Risk: `tetera-proto` is also used by the client; the new types are additive.
  Escalate if: ADR 0059 and the owner's names disagree on the kind's spelling: ASK USER.

- [ ] 11. CI gate before the migration that drops `managed`
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 12. Migration: remove the managed provider and drop the `managed` column (ADR 0059)
  Files:
    - Modify: `services/admin/src/db.rs` (append one entry to `MIGRATIONS`; a test beside the entry)
  Change: one appended entry, in this order: delete from `role_pins`, `catalog_models` and `provider_keys` the rows whose `provider_id` is the id of a provider with `managed = 1`; delete the `settings` row `default_provider_id` when it names that id, and the `default_model` row when it starts with that id and a `/`; delete from `egress_approvals` the rows with `source = 'cpa'`; delete the managed provider row; `ALTER TABLE providers DROP COLUMN managed;` (SQLite 3.35 or later; `libsqlite3-sys` 0.39.1 in `Cargo.lock` bundles it). Test, in the style of the one that finds `CREATE TABLE backup_keys` by `position`: build the database up to the entry before, insert a managed provider with a pin, a catalog row, a key row, the two settings and a `cpa` approval, plus one ordinary provider with the same kinds of rows, run the entry, and assert only the ordinary provider's rows remain and `managed` is not a column. Never edit an earlier entry.
  Commit: `feat(admin): migration that removes the managed provider`
  Done when: `git grep -q 'DROP COLUMN managed' -- services/admin/src/db.rs && git grep -q 'managed_provider_and_its_rows_are_removed' -- services/admin/src/db.rs` exits 0.
  Risk: this is the first migration of the plan and it deletes data: a pin or catalog row of an ordinary provider must survive; `catalog_models` has `ON DELETE CASCADE` only when foreign keys are on, so the entry deletes those rows itself. An install that never had CPA has no managed row and the entry changes nothing but the column.
  Escalate if: step 7 left a SQL statement that still selects `managed` (the test database would fail): fix it in step 7's code and say so in the commit; if it is in code this plan does not own, ASK USER.

- [ ] 13. CI gate after the `managed` migration, before the `search_providers` migration
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 14. Migration: the `search_providers` table (ADR 0059)
  Files:
    - Modify: `services/admin/src/db.rs` (append one entry to `MIGRATIONS`; a test beside the entry)
  Change: one appended entry: `CREATE TABLE search_providers (id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL CHECK (kind IN ('searxng')), url TEXT NOT NULL, position INTEGER NOT NULL, created_at INTEGER NOT NULL);` with a comment that cites ADR 0059, as the `egress_approvals` entry cites ADR 0056. The `kind` list is the closed `SearchKind` list; a new kind needs a new migration. No seed rows: a fresh install and an upgrade both start with no search provider. Test: the table exists after all entries, a second kind is refused by the CHECK, and a provider row survives re-opening the database.
  Commit: `feat(admin): migration for the search_providers table`
  Done when: `git grep -q 'CREATE TABLE search_providers' -- services/admin/src/db.rs` exits 0.
  Risk: an install that has `tool:search` on and no provider sees `search` answer `tool_not_available` after step 22; the setup gap in step 36 says so.
  Escalate if: the owner wants the old `TETERA_SEARXNG_ADDR` value carried into a seeded row: the variable is read only by the front and the admin cannot see it, so ASK USER.

- [ ] 15. CI gate after the `search_providers` migration
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 16. Admin routes for search providers (ADR 0059)
  Files:
    - Create: `services/admin/src/search_providers.rs`
    - Modify: `services/admin/src/lib.rs` (`pub mod search_providers`, four routes under the search providers path)
    - Modify: `services/admin/src/actions.rs` (the three mutating rows)
    - Modify: `docs/openapi/admin.v1.yaml` (`SearchProviderRow`, `SearchProviderInput`, the four operations)
    - Create: `services/admin/tests/search_providers.rs`
  Change: `GET /search/providers` lists rows in `position` order as `{ id, name, kind, url }`; `POST` adds one at the end; `PUT /search/providers/{id}` replaces name, kind, url and `position` (the order is set by the position the admin sends, as for provider order); `DELETE` removes one and closes the gap in `position`. Validation, each a 400 with a sentence: name 1 to 64 characters and unique; kind in `SearchKind::ALL`; url passes `tetera_proto::mcp::valid_search_url`; at most `MAX_SEARCH_PROVIDERS` rows (409 beyond). The same URL twice is allowed (two names). Every change marks the MCP link dirty (`crate::mcp::mark_dirty`) and wakes the egress push, as `put_approval` does. The audit rows are `("search", "provider_add")`, `("search", "provider_update")`, `("search", "provider_remove")`. A row holds no secret; no log line holds the URL beyond the audit layer's route name. Tests: round trip, order after a PUT of positions, each refusal, the audit record exists, and no route is unmapped (`services/admin/tests/actions.rs`).
  Commit: `feat(admin): search provider routes`
  Done when: `git grep -q 'search/providers' -- services/admin/src/lib.rs docs/openapi/admin.v1.yaml && scripts/plan-index.sh --lint docs/plans/01-extension-manifests.md` exits 0.
  Risk: `services/admin/tests/openapi.rs` and `services/admin/tests/actions.rs` fail on CI if a route is missing from either list; update both lists in this commit if they name routes.
  Escalate if: the PUT-with-position rule is ambiguous with concurrent edits (two tabs): ASK USER.

- [ ] 17. Search page: providers list and form (ADR 0059)
  Files:
    - Modify: `services/admin/src/ui/templates/search.html` (the "Search engine" section becomes "Search providers")
    - Modify: `services/admin/src/ui/app.js` (the `SEARXNG_STATES` block near line 1253 and the engines table near line 1301)
    - Test: `tests/e2e/admin.test.js` (the search page test near line 1477)
    - Test: `tests/visual/admin.spec.js` (the `#search-searxng-last` mask)
  Change: the section lists the providers in order with Up, Down, Edit and Remove, and a form with name, kind (one option, SearXNG) and URL; Up and Down send the new positions in one PUT per moved row. A line under the list says in words: "Every query can go to the next provider when one fails or finds nothing; add only services you are willing to send every query to." (the ADR's consequence). The old "last search" line stays and keeps its ids. The engines table and its hint go. Text is written with `textContent`.
  Commit: `feat(admin): search providers on the Search page`
  Done when: `! git grep -q 'search-engines' -- services/admin/src/ui && git grep -q 'search-providers' -- services/admin/src/ui/templates/search.html` exits 0.
  Risk: the visual tests compare screenshots and run on CI only; a changed section needs the mask list updated.
  Escalate if: a visual snapshot must be regenerated: ASK USER.

- [ ] 18. Remove the SearXNG engine list from the admin constants and the reference (ADR 0059)
  Files:
    - Modify: `services/admin/src/constants.rs` (`SEARXNG_ENGINES`, `engine_drift`, the JSON field `searxng_engines`, the name in the list near line 540)
    - Test: `services/admin/tests/search_page.rs` (the `engine_drift` tests)
    - Modify: `services/admin/src/reference.rs` (the pair for the search engine section)
    - Modify: `docs/reference/settings/search.md` (the "Search engine" section, a new "Search providers" section)
  Change: delete the list and its drift check; the reference section "Search providers" says what a provider is, the URL rule, the order and fallback rule, the `search_max_provider_calls` default and the privacy sentence of step 17. Keep the id and anchor the page template uses (`settings/search#search-providers`), and change the template's `section_title` call in the same commit if it names the old one.
  Commit: `refactor(admin): search engines are no longer a fixed list`
  Done when: `! git grep -q 'SEARXNG_ENGINES\|engine_drift' -- services crates && scripts/check-docs.sh` exits 0.
  Risk: `services/admin/tests/reference.rs` checks the pairs both ways against the templates; a pair without a heading fails on CI.
  Escalate if: `scripts/check-constants.sh` reports a baseline problem it did not report before: run `scripts/check-constants.sh --update-baseline` only to lower a count, otherwise ASK USER.

- [ ] 19. The `search_max_provider_calls` limit (ADR 0059)
  Files:
    - Modify: `crates/tetera-proto/src/mcp.rs` (`MIN_SEARCH_MAX_PROVIDER_CALLS` = 1, `DEFAULT_SEARCH_MAX_PROVIDER_CALLS` = `MAX_SEARCH_PROVIDERS - 4`, `MAX_SEARCH_MAX_PROVIDER_CALLS` = `MAX_SEARCH_PROVIDERS`, and a `const _: () = assert!(...)` that the default is at least the minimum)
    - Modify: `services/admin/src/limits.rs` (a row `search_max_provider_calls`, group `mcp`)
    - Modify: `docs/reference/settings/search.md` (a row in the MCP limits table: default 1, minimum 1, maximum 5, count)
    - Test: `services/admin/tests/limits.rs`
  Change: the row follows `search_results`; `MAX_SEARCH_PROVIDERS` is the limit, so the default is 1 and a search calls one provider with no fallback out of the box. The admin page shows it with Save and Reset like the other MCP limits (the page builds its rows from the list, so `services/admin/src/ui/app.js` needs only the label `Providers one search may call` in the labels object near line 1251, which belongs to this commit).
  Commit: `feat(admin): the search_max_provider_calls limit`
  Done when: `git grep -q 'search_max_provider_calls' -- services/admin/src/limits.rs docs/reference/settings/search.md services/admin/tests/limits.rs && scripts/check-docs.sh` exits 0.
  Risk: `services/admin/tests/limits_invariant.rs` may list every limit and its bounds; add the new row there if it does (Test file).
  Escalate if: the minimum cannot be 1 because of the formula `MAX_SEARCH_PROVIDERS - 4` at a different limit: ASK USER.

- [ ] 20. Push the provider list and the cap to the front (ADR 0059)
  Files:
    - Modify: `services/admin/src/mcp_link.rs` (`McpConfig.search_providers`, `McpConfig.search_max_provider_calls`, `build_config`)
    - Modify: `services/mcp-gateway/src/config.rs` (the same two fields, validated against the bounds in `tetera_proto::mcp`)
    - Modify: `docs/openapi/mcp-gateway.v1.yaml` (the `Config` schema near line 369)
    - Test: `services/admin/tests/mcp_link.rs`
    - Test: `services/mcp-gateway/tests/call.rs`
  Change: `search_providers` is `Vec<SearchProviderConfig>` in `position` order, read from the table; `search_max_provider_calls` is `limits::get(conn, "search_max_provider_calls")`. The version hash covers both, so a change is pushed again. The front refuses a config with more than `MAX_SEARCH_PROVIDERS` providers, a cap outside the bounds, or a URL that fails `valid_search_url`, with `bad_request`. The push record in the audit holds no URL (as it holds no key and no user today).
  Commit: `feat(mcp): push the search providers and their cap to the front`
  Done when: `git grep -q 'search_providers' -- services/admin/src/mcp_link.rs services/mcp-gateway/src/config.rs docs/openapi/mcp-gateway.v1.yaml` exits 0.
  Risk: `McpConfig::version()` must stay the same for a config without providers and the default cap, or every front sees a changed version after upgrade; the test pins this with a fixed hash taken before the change.
  Escalate if: the version hash cannot stay stable: that only costs one extra push, so it is fine; say so in the commit.

- [ ] 21. SearXNG adapter and ordered fallback in the front (ADR 0059)
  Files:
    - Modify: `services/mcp-gateway/src/search.rs` (new `searxng_request`, `search_all`)
    - Modify: `services/mcp-gateway/src/constants.rs` (`MAX_SEARXNG_BYTES` becomes `MAX_SEARCH_BODY_BYTES`)
  Change: `searxng_request(client, base_url, query, limit)` builds one request: `POST {base_url}/search` (the saved URL with its path kept, no double slash) with the form `q` and `format=json`, so the query is in no URL or log; no redirect is followed (`redirect::Policy::none()`); the body is read to at most `MAX_SEARCH_BODY_BYTES`; the cause of a failure is not kept. `search_all(providers, max_calls, ...)` tries the providers in order up to `max_calls`, returns the results of the first answer with at least one usable result, moves on after an error, a timeout or an empty answer, and returns the number of calls made. The per-call time limit is the tool timeout minus a second, shared by the calls (a later provider gets what is left). Unit tests use a local server: second provider answers after the first errors; after an empty answer; after a timeout; `max_calls = 1` stops after the first; no provider gives `tool_not_available`; a 301 is not followed. Nothing calls `search_all` yet.
  Commit: `feat(mcp): the SearXNG adapter and ordered fallback`
  Done when: `git grep -q 'fn search_all' -- services/mcp-gateway/src/search.rs && ! git grep -q 'MAX_SEARXNG_BYTES' -- services` exits 0.
  Risk: a body read in chunks must stop at the bound, as `ask` does today; the new function is unused in this commit, so keep it `pub` to avoid a dead-code failure under `-D warnings`.
  Escalate if: SearXNG's JSON answer differs from the parse in `search.rs` for an instance with a path prefix: ASK USER.

- [ ] 22. Wire `search` to the configured providers and remove `TETERA_SEARXNG_ADDR` (ADR 0059)
  Files:
    - Modify: `services/mcp-gateway/src/search.rs` (`handler_for` takes the proxy URL, not an address)
    - Modify: `services/mcp-gateway/src/registry.rs` (`Registry::builtin`)
    - Modify: `services/mcp-gateway/src/lib.rs` (the `searxng_addr` field and the `Gateway::new` argument)
    - Modify: `services/mcp-gateway/src/main.rs` (the `TETERA_SEARXNG_ADDR` read)
    - Test: `services/mcp-gateway/tests/common/mod.rs`
  Change: the handler reads `c.config.search_providers` and `c.config.search_max_provider_calls` at each call and calls `search_all`; its client goes through `TETERA_MCP_TOOLS_PROXY_URL` when set (`reqwest::Proxy::all(...)`, as `fetch::client` does for `TETERA_EGRESS_PROXY_URL`) and direct when unset. No providers answers `tool_not_available`. The result is `{ "results": [...], "provider_calls": n }`; `store.note` records the outcome of the last call as before. `tests/call.rs` and `tests/common/mod.rs` start the gateway with providers in the pushed config instead of an address.
  Commit: `feat(mcp): search uses the configured providers`
  Done when: `! git grep -q 'searxng_addr\|TETERA_SEARXNG_ADDR' -- services/mcp-gateway/src` exits 0.
  Risk: the egress proxy sees `CONNECT host:port` for an https provider and an absolute-form request for an http one; the `mcp-tools` entry built in step 31 must carry `plain_http` for an http provider (the test in that step checks it).
  Escalate if: the gateway's call tests need a real proxy to prove the route: leave that proof to the smoke test in step 23.

- [ ] 23. Update the smoke run and the front's OpenAPI text for providers (ADR 0059)
  Files:
    - Modify: `scripts/smoke.sh` (the `TETERA_SEARXNG_ADDR=` assignment near line 111; a provider is added through the admin API once the admin is up)
    - Modify: `docs/openapi/mcp-gateway.v1.yaml` (the text near line 137 that says `search` answers `tool_not_available` when `TETERA_SEARXNG_ADDR` is unset)
  Change: the smoke run adds one search provider with `POST /api/admin/v1/search/providers` (name `smoke`, kind `searxng`, url `http://127.0.0.1:$SEARX_PORT`) before its first search, then waits for the push as it does for the permissions. The stand-in `tests/e2e/searxng_mock.py` stays: it plays the external SearXNG. The OpenAPI text says `search` answers `tool_not_available` when no search provider is configured.
  Commit: `test(smoke): the stand-in SearXNG is a search provider`
  Done when: `! git grep -q 'TETERA_SEARXNG_ADDR' -- scripts docs/openapi services crates tests && bash -n scripts/smoke.sh` exits 0.
  Risk: the smoke run needs the admin API key it already uses; the hit counts (`_hits` is 2) must not change.
  Escalate if: the smoke run has no way to reach the admin API at that point of the script: ASK USER.

- [ ] 24. CI gate before the provider-call count (ADR 0059)
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green, including the smoke job.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 25. The model-gateway takes a provider-call report (ADR 0059)
  Files:
    - Modify: `services/model-gateway/src/approval.rs` (`QuickCounts::add_extra`, the handler `provider_calls`)
    - Modify: `services/model-gateway/src/lib.rs` (the route and the path list near line 247)
    - Modify: `crates/tetera-proto/src/approval.rs` (`ProviderCallsReport { generation_id, user, provider_calls }`)
    - Modify: `docs/openapi/model-gateway.v1.yaml` (the provider-calls operation)
    - Test: `services/model-gateway/tests/api.rs`
  Change: `POST /approvals/quick-search/provider-calls` adds `provider_calls - 1` to the reply's search count and to the user's hourly list, after the search, and never refuses: the count may pass a limit, and the next approval is then refused by the existing rules (`QuickSearchQueryCount`, `QuickSearchHourlyLimit`). `provider_calls` is 1 to `MAX_SEARCH_PROVIDERS`; another value is `bad_request`. The handler needs the same `generation_id` and `user` checks as `quick_search`. No span is opened: the route calls no model and no provider, and it signs nothing. Tests: a report of 3 moves a reply with a limit of 3 queries to "limit reached" for the next approval; a report of 1 changes nothing; 0 and 6 are refused.
  Commit: `feat(model-gateway): count provider calls after a search`
  Done when: `git grep -q 'provider-calls' -- services/model-gateway/src/lib.rs docs/openapi/model-gateway.v1.yaml services/model-gateway/tests/api.rs` exits 0.
  Risk: an approval-path change; a wrong count lets a model spend more queries than the limits say. `services/model-gateway/tests/openapi.rs` fails on CI if the route is missing from the OpenAPI file. The route must be on the server's listener only, like `/approvals/quick-search`.
  Escalate if: the existing approval code cannot take a count without a span (the span rule in AGENTS.md): ASK USER.

- [ ] 26. The front reports the count and the server passes it on (ADR 0059)
  Files:
    - Modify: `services/mcp-gateway/src/call.rs` (the answer of a successful call)
    - Modify: `docs/openapi/mcp-gateway.v1.yaml` (the call answer gains `provider_calls`)
    - Modify: `services/server/src/gateway.rs` (`report_provider_calls`, next to `approve_quick_search`)
    - Modify: `services/server/src/quick_search.rs` (`approved_call` reports after a `search` call)
    - Test: `services/server/tests/quick_search.rs`
  Change: `call.rs` moves `provider_calls` out of the tool result into the answer (`{ "result": ..., "untrusted": true, "provider_calls": n }`), so the model never sees it; a tool without the member answers as before. After an approved `search` call returns, `approved_call` sends `ProviderCallsReport` to the model-gateway; a failed report is ignored (the call has happened; the next approval is still counted by the base count). Fetch calls and research tool calls send nothing. Tests: the server reports 2 after a fallback search; reports nothing for fetch.
  Commit: `feat(server): report provider calls after a quick search`
  Done when: `git grep -q 'report_provider_calls' -- services/server/src` exits 0.
  Risk: the `untrusted` result is still the only thing the model sees; the count is outside it. The server must not put the user's query in the report (only the ids and the count).
  Escalate if: a research task needs the same count: the ADR names the query limits only, so ASK USER before adding it.

- [ ] 27. CI gate after the provider-call count (ADR 0059)
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 28. Manifest format: `any_public` and egress `from = "configured_urls"` (ADR 0059)
  Files:
    - Modify: `crates/tetera-proto/src/manifest.rs` (`Egress`, a `validate` function, tests)
  Change: `Egress.host` gets `#[serde(default)]`; new `pub any_public: bool` (default false) and `pub from: Option<EgressFrom>` with `enum EgressFrom { ConfiguredUrls }` serialized `configured_urls`. `Manifest::validate()` accepts an egress entry only if exactly one of these holds: `host` is set, `any_public` is true, `from` is set; `any_public` and `from` take no `host`, `port`, `plain_http` or `relay`. `Manifest::parse` calls it and returns `BadRequest` on a failure. `Kind::Search` stays. Tests: the existing sample and its round trip still pass unchanged; `any_public = true` parses; `from = "configured_urls"` parses; `host` with `any_public` is refused; an empty egress entry is refused; an unknown `from` is refused.
  Commit: `feat(proto): manifest egress any_public and configured_urls`
  Done when: `git grep -q 'configured_urls' -- crates/tetera-proto/src/manifest.rs` exits 0.
  Risk: additive only (ADR 0059 consequences); a manifest written for E4.1 must parse as before.
  Escalate if: the E4.1 tests need editing to pass: that is a loosened test, ASK USER.

- [ ] 29. Egress approvals are accepted for source `mcp-tools` (ADR 0059)
  Files:
    - Modify: `services/admin/src/egress_link.rs` (`APPROVAL_SOURCES`, `checked`)
    - Modify: `docs/openapi/admin.v1.yaml` (the source description of the approvals operation)
    - Test: `services/admin/tests/egress.rs`
  Change: `checked` accepts a source in `SOURCES` or `APPROVAL_SOURCES = ["mcp-tools"]`; `SOURCES` is unchanged, because the admin pushes only the sources the proxy reports a listener for. An approval for `mcp-tools` lifts the private ban on the matching entry built from a saved search URL and is audited like the others (`("egress", "approval_add")`). Tests: an approval for `mcp-tools` is saved and appears in the push once the entry exists; an approval for an unknown source is still refused.
  Commit: `feat(admin): egress approvals for the mcp-tools source`
  Done when: `git grep -q 'APPROVAL_SOURCES' -- services/admin/src/egress_link.rs` exits 0.
  Risk: this changes who can reach what (an approval opens a private address for the front); AGENTS.md says to stop and ask first for network changes: ADR 0059 states this rule, so it is covered, but the owner sees it in the PR.
  Escalate if: `read_approvals` or the proxy refuses an approval for a source that has no matching entry: ASK USER.

- [ ] 30. Create the `search` and `fetch` manifests (E4.2a)
  Files:
    - Create: `crates/tetera-proto/manifests/search.toml`
    - Create: `crates/tetera-proto/manifests/fetch.toml`
    - Modify: `crates/tetera-proto/src/manifest.rs` (`builtin()`, `by_name()`, tests)
  Change: `search.toml`: `name = "search"`, `kind = "search"`, `effect = "read"`, `permission = "search"`, `inputs` is the schema `{"type":"object","required":["query"],"properties":{"query":{"type":"string","maxLength":200}}}` (the one in `services/mcp-gateway/src/registry.rs`), one egress entry `from = "configured_urls"`, `hash = "builtin"`. `fetch.toml`: `name = "fetch"`, `kind = "fetch"`, `effect = "read"`, `permission = "fetch"`, inputs `{"type":"object","required":["url"],"properties":{"url":{"type":"string"}}}`, one egress entry `any_public = true` (the stated exception), `hash = "builtin"`. `builtin()` parses both with `include_str!` and returns them in the order of `mcp::TOOLS`; `by_name(&str)` finds one. Tests: both parse and validate; the names equal `mcp::TOOLS`; the `inputs` of each equal the schema in the registry (copied into the test as a literal).
  Commit: `feat(proto): search and fetch manifests`
  Done when: `test -f crates/tetera-proto/manifests/search.toml && git grep -q 'fn builtin' -- crates/tetera-proto/src/manifest.rs` exits 0.
  Risk: two copies of the schema (manifest and registry) can drift; the test pins them. Making the registry read its schema from the manifest is not part of this plan.
  Escalate if: `toml` 0.5 cannot read an inline table for `inputs`: use a `[inputs]` table; if neither parses, ASK USER.

- [ ] 31. Build egress from the enabled tools' manifests (E4.2b)
  Files:
    - Modify: `services/admin/src/egress_link.rs` (`build_tagged`, the module comment, origin tags)
    - Modify: `services/admin/src/constants.rs` (`SEARXNG_EGRESS_HOSTS`, its test near line 571)
    - Modify: `services/admin/src/ui/app.js` (the origin label `searxng_hosts: 'SEARXNG_EGRESS_HOSTS'` near line 1372)
    - Test: `services/admin/tests/egress.rs`
    - Test: `services/admin/tests/mcp_page.rs`
  Change: for each manifest in `manifest::builtin()` whose tool is on (`mcp::tools_config`): an egress entry with `host` adds one entry; `any_public` adds `any_public` entries for 443 and for 80 with `plain_http` (as the `fetch` vector does now); `from = "configured_urls"` adds one entry per saved search provider through `entry_of_url`. The source of an entry is `mcp-tools` unless it is `any_public`, which goes to `fetch`. A tool that is off adds nothing, so removing a manifest or switching its tool off drops its egress and its credentials. The origin tag is `manifest`. `SEARXNG_EGRESS_HOSTS` and its test are deleted; no constant names a tool. Tests: with `search` on and two providers, `mcp-tools` has two entries and `plain_http` is set only for the `http` one; with `search` off it has none; `fetch` off drops the `fetch` entries; the ban on private addresses still lifts only through an approval (step 29).
  Commit: `feat(admin): egress built from tool manifests`
  Done when: `! git grep -q 'SEARXNG_EGRESS_HOSTS\|searxng_hosts' -- services crates` exits 0.
  Risk: the proxy refuses a config naming a source with no listener (`services/egress-proxy/src/lib.rs:117`); the existing `status.sources` filter in `build_tagged` stays. The egress page's text for origins must stay in step with `app.js`.
  Escalate if: a manifest needs a source other than `mcp-tools` and `fetch`: that needs a compose edit, ASK USER.

- [ ] 32. CI gate before the approval path change (E4.3)
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 33. The approval path reads the tool and its arguments from the manifest (E4.3a)
  Files:
    - Modify: `services/model-gateway/src/approval.rs` (`shape`, the `TOOLS.contains` check in `quick_search` and its twin in `research`)
    - Test: `services/model-gateway/tests/api.rs`
  Change: the real file is `services/model-gateway/src/approval.rs` (the old plan's `call.rs` does not exist in model-gateway). A tool is known when `manifest::by_name(&req.tool)` finds a manifest; `shape` takes the manifest and chooses the argument rule by `Kind` (`Search`: one non-blank `query` within `max_chars`, destination empty; `Fetch`: one `url`, destination is the host) instead of `tool == "search"`. The error codes stay (`QuickSearchTool`, `QuickSearchArguments`). Tests: each existing quick-search and research test passes unchanged; a tool name outside the manifests is refused with `QuickSearchTool`.
  Commit: `refactor(model-gateway): take the tool rules from the manifest`
  Done when: `! git grep -q 'tool == "search"' -- services/model-gateway/src/approval.rs && git grep -q 'manifest::by_name' -- services/model-gateway/src/approval.rs` exits 0.
  Risk: an approval-path change: a tool must never become approvable that was not before; the manifests list exactly `search` and `fetch`, as `mcp::TOOLS`.
  Escalate if: a test has to change to pass: that is a loosened test, ASK USER.

- [ ] 34. The approval path follows the manifest's `effect` (E4.3b)
  Files:
    - Modify: `services/model-gateway/src/approval.rs` (`QuickCounts::reserve` and `release` take a `Kind`; the effect check)
    - Test: `services/model-gateway/tests/api.rs`
  Change: `reserve` and `release` count by the manifest's `Kind` (a search counts toward queries and the hourly limit, a fetch toward pages) instead of the `search: bool`. These two routes sign only `Effect::Read`; a manifest with `side_effect` or `outward` is refused with `QuickSearchTool` here, because those effects go through `POST /decide` and the judge (P6.7), not through fixed rules. `search` and `fetch` are both `read`, so nothing changes for them. Tests: the counts and refusals match the existing ones; a test manifest with `effect = "outward"` (built in the test, not shipped) is refused.
  Commit: `refactor(model-gateway): approval path from the manifest effect`
  Done when: `! git grep -q 'search: bool' -- services/model-gateway/src/approval.rs && git grep -q 'Effect::Read' -- services/model-gateway/src/approval.rs` exits 0.
  Risk: the same as step 33, and the hourly count is tied to `Kind::Search`: a later search-kind tool shares the hourly limit, which is the intended reading of "query limits".
  Escalate if: `POST /decide` needs the manifest effect too: it is plan 09's, so note it in the PR and ASK USER.

- [ ] 35. CI gate after the approval path change (E4.3)
  Files: none
  Change: `git push -u origin agent/extension-manifests`, then ask @logs for the CI result of HEAD.
  Commit: none (the tick goes in the next step's commit)
  Done when: @logs reports every CI job on HEAD green.
  Risk: none.
  Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.

- [ ] 36. The setup gaps endpoint with the first arms (E2.1a)
  Files:
    - Create: `services/admin/src/setup.rs`
    - Modify: `services/admin/src/lib.rs` (`pub mod setup`, the session-only gaps route)
    - Modify: `docs/openapi/admin.v1.yaml` (the gaps operation, `SetupGap`)
    - Create: `services/admin/tests/setup.rs`
  Change: `enum Need { FeatureOn, Approved, EgressOk, PrivateApproval, Permission, Basics }` and `struct Gap { key, need, text, fix, href }`; functions `provider_needs(conn)`, `manifest_needs(conn)` and `feature_needs(conn)` each return `Vec<Gap>`, and `gaps(conn)` joins them. Arms, each added now because a feature needs it today: `FeatureOn` (a feature in `constants::FEATURES` is off only because a tool it needs is off: "Quick search needs the `search` tool turned on"); `EgressOk` (a tool whose manifest says `from = "configured_urls"` is on and `search_providers` is empty: "Search is on but no search provider is saved"; this is the gap the upgrade leaves); `PrivateApproval` (a saved provider URL whose host is a literal private IP, by `tetera_proto::egress`'s address check, with no `mcp-tools` approval); `Permission` (a tool is on and no user holds it); `Approved` comes in step 37; `Basics` holds the old browser gaps, moved in steps 38 to 40. The old arms `Tested`, `ListUsable`, `PrivateOk`, `ContextLimit`, `Credential` and `Restarted` have no feature that needs them yet and are added by the plan that first does. The route answers `{ "gaps": [...] }`, and the OpenAPI file matches. Tests: a fresh database has the `FeatureOn` gaps; turning `search` on with no provider adds the `EgressOk` gap; adding a provider removes it; a literal `http://10.0.0.5` provider gives `PrivateApproval` until the approval is saved.
  Commit: `feat(admin): the setup gaps endpoint with the first arms`
  Done when: `git grep -q 'setup/gaps' -- services/admin/src/lib.rs docs/openapi/admin.v1.yaml && git grep -q 'fn provider_needs' -- services/admin/src/setup.rs` exits 0.
  Risk: the route must be session-only (`GET /setup` is the open one and answers booleans only); a gap's text names no URL, host or user. `services/admin/tests/openapi.rs` lists routes and fails on CI if the new one is missing.
  Escalate if: the `FeatureOn` rule does not match `mcp::feature_on` for a feature with its own `settings` row: ASK USER.

- [ ] 37. The unapproved-model gap (E2.1b)
  Files:
    - Modify: `services/admin/src/roles.rs` (a `pub(crate) fn unapproved_pins(conn)` beside `saved` and `approved`)
    - Modify: `services/admin/src/setup.rs` (the `Approved` arm in `provider_needs`)
    - Test: `services/admin/tests/setup.rs`
    - Test: `services/admin/tests/roles.rs`
  Change: today a role-list entry whose model is no longer approved is skipped without a word when the pins are pushed (`approved(conn, &pin)` in `roles.rs`). `unapproved_pins` returns those pins; `provider_needs` makes each a gap `Approved` with the text "Role <role> points at <provider>/<model>, which is no longer approved." and the fix "Choose model" linking to `/admin/providers/#roles-section`. The push to the gateway is unchanged (the pin is still skipped). Tests: approve a model, pin it to a role, remove it from the catalog, and see the gap; approving it again removes the gap; the pushed pins are the same as before.
  Commit: `fix(admin): show a role pin whose model is no longer approved`
  Done when: `git grep -q 'fn unapproved_pins' -- services/admin/src/roles.rs && git grep -q 'Need::Approved' -- services/admin/src/setup.rs` exits 0.
  Risk: the gap text holds a provider id and a model name, which are the admin's own settings, not secrets.
  Escalate if: roles may name a model of a deleted provider (no row at all): treat it as unapproved; if the test shows a different state, ASK USER.

- [ ] 38. Move the provider, catalog and user gaps to the server (E2.2a)
  Files:
    - Modify: `services/admin/src/setup.rs` (`Need::Basics` rows `no-provider`, `no-model`, `no-default-model`, `no-user`, `no-client`)
    - Test: `services/admin/tests/setup.rs`
  Change: port the first five rows of `SETUP_GAPS` in `services/admin/src/ui/app.js` (the real file; the old plan said `services/admin/src/app.js`), with the same keys, texts, fix labels and hrefs, reading `providers`, `catalog_models` and the default model, `users` and `clients` from the database. Test: one case per row, with the text copied from `app.js`.
  Commit: `refactor(admin): the provider, model and user gaps come from the server`
  Done when: `git grep -q 'no-default-model' -- services/admin/src/setup.rs services/admin/tests/setup.rs` exits 0.
  Risk: the browser rows test the data the page already has (`d.providers`), the server tests the database; they must give the same answer, so each test mirrors the row's condition.
  Escalate if: a row's data (clients) is not in `admin.db` because the server keeps it: the admin reads it through its server link then; if that needs a new server route, ASK USER.

- [ ] 39. Move the backup and host name gaps to the server (E2.2b)
  Files:
    - Modify: `services/admin/src/setup.rs` (`no-backup-key`, `backup-destination`, `no-backup-yet`, `drill-due`, `no-hostname`)
    - Test: `services/admin/tests/setup.rs`
  Change: port the five rows with the same keys, texts and hrefs, from the backup schedule (`backup_schedule`, `services/admin/src/backup_schedule.rs`) and the network settings (`services/admin/src/network.rs`). Tests: one case per row.
  Commit: `refactor(admin): the backup and host name gaps come from the server`
  Done when: `git grep -q 'drill-due' -- services/admin/src/setup.rs services/admin/tests/setup.rs` exits 0.
  Risk: `backup-destination` depends on whether the destination is writable, a check the schedule status makes by touching the disk; reuse the schedule's own function and do not add a second check.
  Escalate if: the schedule status needs the async state and not the connection: pass what it needs into `gaps`; if that changes the signature used by the earlier steps, ASK USER.

- [ ] 40. The browser takes the setup gaps from the endpoint (E2.2c)
  Files:
    - Modify: `services/admin/src/setup.rs` (`role-worker-no-model`, `role-writer-no-model`)
    - Modify: `services/admin/src/ui/app.js` (delete `SETUP_GAPS`, `setupGapItems` and `hasRolePin`; read the gaps endpoint)
    - Test: `services/admin/tests/setup.rs`
    - Test: `tests/e2e/admin.test.js`
  Change: port the last two rows (a role with no pin), then replace the browser logic: the page fetches the endpoint with its other data and builds the attention items from `gaps` (`{ key: 'gap-' + key, severity: 'warning', source: 'setup', text, fix, href }`), so every gap, old and new, shows in the same place. Text is set with `textContent`. The browser tests that checked a gap now start from the endpoint's answer.
  Commit: `refactor(admin): move SETUP_GAPS server-side`
  Done when: `! git grep -q 'SETUP_GAPS' -- services/admin/src/ui && git grep -q 'setup/gaps' -- services/admin/src/ui/app.js` exits 0.
  Risk: a page that cannot reach the endpoint shows no gaps; show one attention item "The setup checks could not be read." in that case, so silence is never a pass. The browser tests run on CI only.
  Escalate if: a gap shown before is missing from the endpoint's answer for the same data: ASK USER.

## Out of scope
- Plugin systems, generic manifest-defined HTTP search, and search kinds other than SearXNG (ADR 0059).
- A judge for search or fetch queries or results (ADR 0059 leaves the judge design unchanged).
- Per-tool egress listeners and compose edits for a tool that must not share reach.
- Counting research tool calls toward the provider-call count.
- The setup arms `Tested`, `ListUsable`, `PrivateOk`, `ContextLimit`, `Credential` and `Restarted`: the plan whose feature first needs one adds it.
- Deleting the old `cpa-config` and `cpa-auth` volumes and the leftover `admin-secrets` files: the owner's manual steps, already in `docs/guide.md`.
- Editing `.github/workflows/` (gate G2) and accepting ADRs.
