---
status: accepted
---
# 02. Constants in one place
Goal: put every tunable number, string and duration in `crates/tetera-proto/src/constants.rs` or `services/admin/src/constants.rs`, one fact in one place, until `scripts/constants-baseline.txt` is gone and `scripts/check-constants.sh` fails on any new literal.
Branch: agent/constants
Base: agent/extension-manifests
Previous: [01. Search providers and extension manifests](01-extension-manifests.md) · Next: [03. UI tokens and components](03-ui-tokens.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `02-constants.md` (steps C1.0 to C1.12 and C2.1 to C2.8), which was stage S3 of `_archive/standards.md`. Old branch `refactor/constants`; the stage's PR title was `refactor(proto): two constants files and no literals outside them`.
- **Cross-plan dependency on plan 01.** Plan 01 runs first. It deletes `services/cpa-supervisor/`, `services/admin/src/cpa.rs`, `SEARXNG_EGRESS_HOSTS`, `SEARXNG_ENGINES` and the `CPA_LOGIN_*` constants, and adds the search-provider constants (`MAX_SEARCH_PROVIDERS`, `MIN/DEFAULT/MAX_SEARCH_MAX_PROVIDER_CALLS`) to `crates/tetera-proto/src/mcp.rs` and renames `MAX_SEARXNG_BYTES` to `MAX_SEARCH_BODY_BYTES` in `services/mcp-gateway/src/constants.rs`. So:
  - The old module `cpa_supervisor` is dropped from C1.0, and old step C2.7 only checks that the crate and its baseline lines are gone.
  - At HEAD (before plan 01) `scripts/constants-baseline.txt` has 105 lines, two of them about CPA (`services/admin/src/cpa.rs`, `services/cpa-supervisor/src/lib.rs`). Those lines, and a few counts, may be gone or different when this plan runs. Every step says "re-count before the step": run `wc -l < scripts/constants-baseline.txt` first, and compare with that number, never with 105.
  - A step moves the values a file holds on the day the step runs, so a constant plan 01 added or renamed moves with the rest of its file.
- **How the check works** (`scripts/check-constants.sh`): it counts, per file, a `const` or `static` holding a number, string or array literal, and `Duration::from_*` called with a number, in non-test Rust under `services/` and `crates/`. `// fixed: <why>` exempts the next line. Two files are exempt: `services/admin/src/constants.rs` and `services/mcp-gateway/src/constants.rs`. `10 * 60` is not a literal for the check, so a constant written that way is not counted. The baseline `scripts/constants-baseline.txt` has one line `<count> <file>` per file and only shrinks: the check fails when a file is above its count, and also when it is below its count and the baseline was not lowered. After a step, run `scripts/check-constants.sh --update-baseline` (shrink-only: it lowers counts and drops cleared files, never raises).
- **What "baseline smaller" means per step.** A line leaves the baseline only when a file reaches zero. Where a step lowers a count but clears no file, Done when compares the sum (`awk '{s+=$1} END{print s}' scripts/constants-baseline.txt`) instead of the line count. Where a step moves no counted literal (the constant is written `10 * 60`, or only inline numbers change), Done when uses `git grep` to show the single constant is used in all the named files and the literal is gone.
- **Step size.** The destination constants file and `scripts/constants-baseline.txt` do not count toward the "about 5 files" of a step. `cargo test` and `npm test` run on CI at the end of the plan, not per step.
- **Rules kept from `_archive/standards.md`:**
  - Every fact lives in one place. Only tunables move into constants; a protocol fact or security parameter stays beside its code with `// fixed: <why>` (anthropic-version, the hash-chain GENESIS, `NONCE_LEN`, audit key KDF parameters, file modes, default ports 80 and 443, copy buffer sizes).
  - Bounds are build-time only. Each tunable has `DEFAULT_*`, plus `MIN_*` and `MAX_*` when the admin may change it.
  - No value changes: a step moves a number, it does not change it. A caller that read 200 still reads 200.
  - One concern per commit, with the exact subject below. Tests and docs go in the same commit as the code.
  - Never get past a check: no new baseline entry and no disable comment to make a check pass. The baseline only shrinks, never grows.
- **Open owner decision, budget percentages** (from `_proposals/standards-later.md`): `services/model-gateway/src/task.rs` 75/90, `services/admin/src/budget_watch.rs` 80/100, `crates/tetera-proto/src/alerter.rs` 90/100 and 75/80/90/100: do not merge; each gets its own named constant. The final split is open. A step that meets one of these values gives it a constant of its own and does not unify it with another.
- **Layout of the shared file** (C1.0a): `crates/tetera-proto/src/constants.rs` holds one `pub mod` per owner: `links`, `service`, `server`, `model_gateway`, `mcp`, `quick_search`, `research`, `auditor`, `alerter`, `egress`, `settings`. Old modules re-export (`pub use crate::constants::mcp::*;`) so no call site changes. Each `*Limits` struct stays in its module with `validate()`; only the numbers move.
- **Gap in the old plan.** C2.1 to C2.7 do not cover every baselined file: `crates/tetera-proto/src/` (`links.rs`, `paths.rs`, `problem.rs`, `egress.rs`, `alerter.rs`, `lib.rs`), `crates/tetera-service/src/`, `services/bootstrap/src/`, `services/admin/build.rs` and `services/admin/build_render.rs` stay in the baseline. C2.8 would never reach zero without them, so they are added to C2.8a to C2.8e and C2.2g, each titled `(C2.8x)` or `(C2.2g)`.
- **Real paths** (the old plan named some loosely): `quick_search` in C1.4 is `crates/tetera-proto/src/quick_search.rs`; the pairing code constant is `CLIENT_PAIR_CODE_TTL_SECS` in `services/server/src/auth.rs` and `PAIR_CODE_TTL_SECS` in `services/admin/src/constants.rs`; the passphrase messages are in `services/admin/src/admin_api.rs`, `services/admin/src/backup_key.rs` and `crates/tetera-service/src/backup.rs`; `tetera-audit` does not depend on `tetera-proto` yet (C1.1b adds the dependency).
- **Conventions:** commit scopes are the ones in `CONTRIBUTING.md` (`proto`, `server`, `admin`, `auditor`, `model-gateway`, `alerter`); an example of a constant that reads from the shared file is `DEFAULT_GENERATION_TIMEOUT_SECS` in `services/admin/src/constants.rs`.

## Steps

- [ ] 1. Create the shared constants file and exempt it (C1.0a)
  Files:
    - Create: `crates/tetera-proto/src/constants.rs`
    - Modify: `crates/tetera-proto/src/lib.rs` (add `pub mod constants;`)
    - Modify: `scripts/check-constants.sh` (`EXEMPT_FILES`)
    - Modify: `CONTRIBUTING.md` (the Constants convention, line 109, and the `check-constants.sh` line 38)
  Change: `constants.rs` holds one empty `pub mod` per owner: `links`, `service`, `server`, `model_gateway`, `mcp`, `quick_search`, `research`, `auditor`, `alerter`, `egress`, `settings`. There is no `cpa_supervisor` module: plan 01 deletes that crate. Add `crates/tetera-proto/src/constants.rs` to `EXEMPT_FILES` (the old plan missed this: without it the new file's literals count as violations). `CONTRIBUTING.md` names the three files: the proto file, `services/admin/src/constants.rs` and, until C1.0d, `services/mcp-gateway/src/constants.rs`. Each tunable gets `DEFAULT_*`, plus `MIN_*` and `MAX_*` when the admin may change it.
  Commit: `refactor(proto): one constants file with re-exports`
  Done when: `test -f crates/tetera-proto/src/constants.rs && grep -q 'crates/tetera-proto/src/constants.rs' scripts/check-constants.sh && scripts/check-constants.sh` exits 0. The baseline cannot shrink here: no counted literal moves, so `git diff --quiet -- scripts/constants-baseline.txt` also exits 0.
  Risk: an empty `pub mod` is dead code; the workspace lints must not deny it (`pub` items are not reported).
  Escalate if: the check reports a file above its baseline after the exemption: ASK USER.

- [ ] 2. Move the MCP, quick-search and research constants (C1.0b)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`mcp`, `quick_search`, `research`)
    - Modify: `crates/tetera-proto/src/mcp.rs`
    - Modify: `crates/tetera-proto/src/quick_search.rs`
    - Modify: `crates/tetera-proto/src/research.rs`
  Change: move every `MIN_*`, `DEFAULT_*`, `MAX_*` and list constant of the three modules into the matching module of `constants.rs`, value for value. Each old module keeps `pub use crate::constants::<name>::*;` so no caller changes. The `*Limits` structs and their `validate()` stay where they are; only numbers move. Constants plan 01 added to `mcp.rs` (`MAX_SEARCH_PROVIDERS`, `MIN/DEFAULT/MAX_SEARCH_MAX_PROVIDER_CALLS`) move with the rest. A protocol fact keeps `// fixed: <why>`.
  Commit: `refactor(proto): one constants file with re-exports (mcp, search, research)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` (the three files leave the baseline).
  Risk: a re-export glob hides a name clash between two modules; the compiler reports it on CI.
  Escalate if: a value would change to make a module compile: ASK USER.

- [ ] 3. Move the audit and PII constants (C1.0c)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`auditor`, `settings`)
    - Modify: `crates/tetera-proto/src/audit.rs`
    - Modify: `crates/tetera-proto/src/pii.rs`
  Change: `DEFAULT_UNSEAL_IDLE_MINUTES` and `DEFAULT_UNSEAL_TOTAL_MINUTES` go to `settings`; the PII type names (`EMAIL`, `PHONE` and the rest), `PII_TYPES`, `MAX_TERMS`, `MIN_TERM_CHARS` and `MAX_TERM_CHARS` go to a `pii` module added to `constants.rs`. The old modules re-export, as in C1.0b.
  Commit: `refactor(proto): one constants file with re-exports (audit, pii)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` (`audit.rs` and `pii.rs` in `crates/tetera-proto/src/` leave the baseline).
  Risk: `crates/tetera-proto/src/audit.rs` holds more than constants; move only the literals.
  Escalate if: a value would change: ASK USER.

- [ ] 4. Move the link, egress and path constants (C1.0d)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`links`, `egress`)
    - Modify: `crates/tetera-proto/src/links.rs`
    - Modify: `crates/tetera-proto/src/egress.rs` (`RECENT_DENIED`, `DRAIN_MILLIS`, `REASON_HEADER`; the `V4` and `V6` range tables stay with a fixed-comment: IANA special-use address blocks)
    - Modify: `services/mcp-gateway/src/lib.rs` (`mod constants;`)
    - Delete: `services/mcp-gateway/src/constants.rs`
  Change: the link names move to `links`, the egress values to `egress`. The front's constants (`MAX_ONE_TIME_IDS`, `MAX_REMEMBERED_TASKS`, `MAX_SEARCH_BODY_BYTES` as renamed by plan 01, `MAX_TITLE_CHARS`, `MAX_SNIPPET_CHARS`, `MAX_URL_CHARS`) move to a `front` submodule of `constants::mcp`. In `services/mcp-gateway/src/lib.rs`, replace `mod constants;` with `use tetera_proto::constants::mcp::front as constants;` so `use crate::constants::...` in `search.rs`, `fetch_rules.rs` and `approval.rs` keeps compiling unchanged. Remove `services/mcp-gateway/src/constants.rs` from `EXEMPT_FILES` in `scripts/check-constants.sh` and from the `CONTRIBUTING.md` sentence (the two edits are one line each; the file count stays about 5 because the constants file does not count).
  Commit: `refactor(proto): one constants file with re-exports (links, egress, front)`
  Done when: `test ! -e services/mcp-gateway/src/constants.rs && ! grep -q 'services/mcp-gateway/src/constants.rs' scripts/check-constants.sh`, and with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` (`links.rs` leaves the baseline).
  Risk: the front's `lib.rs` is also edited by plan 01; re-read it before the edit. The admin's own values already live in `services/admin/src/constants.rs`, so it needs no growth here.
  Escalate if: the front's constants are not the six listed (plan 01 changed them more than described): ASK USER.

- [ ] 5. One audit retention floor and cap for the server, the admin and the auditor (C1.1a)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`settings::MIN_AUDIT_RETENTION_DAYS` = 7, `settings::MAX_AUDIT_RETENTION_DAYS` = 3650)
    - Modify: `services/server/src/snapshot.rs`
    - Modify: `services/admin/src/constants.rs`
    - Modify: `services/auditor/src/lib.rs` (`MAX_RETENTION_DAYS`)
  Change: `snapshot.rs`, the admin and the auditor read the two bounds from `tetera_proto::constants::settings`. The old names stay as `pub use ... as ...` re-exports where a caller uses them (`services/admin/src/admin_api/settings.rs` imports them from the admin constants).
  Commit: `refactor(proto): audit retention bounds in one place`
  Done when: `! git grep -nE 'MIN_AUDIT_RETENTION_DAYS: u32 = |MAX_AUDIT_RETENTION_DAYS: u32 = |MAX_RETENTION_DAYS: u32 = ' -- services` exits 0, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)" -lt "$s" ]` (no file clears yet, so the line count does not drop; the sum does).
  Risk: `DEFAULT_RETENTION_DAYS` (30) in the auditor stays; only the cap moves.
  Escalate if: the floor 7 and the cap 3650 do not read the same in the three places before the step: ASK USER.

- [ ] 6. The audit crate reads the same floor, and a test ties it to the trigger (C1.1b)
  Files:
    - Modify: `crates/tetera-audit/Cargo.toml` (add the `tetera-proto` path dependency)
    - Modify: `Cargo.lock` (the `tetera-audit` block gains `"tetera-proto"`)
    - Modify: `crates/tetera-audit/src/lib.rs` (`MIN_RETENTION_DAYS`)
    - Test: `crates/tetera-audit/src/tests.rs`
  Change: `MIN_RETENTION_DAYS` becomes `pub use tetera_proto::constants::settings::MIN_AUDIT_RETENTION_DAYS as MIN_RETENTION_DAYS;` so the auditor's uses keep working. The SQLite triggers keep their `7 * 86400` (a migration is never edited). A new test in `tests.rs` named `the_trigger_floor_matches_the_retention_floor` inserts a span `MIN_RETENTION_DAYS - 1` days old and one `MIN_RETENTION_DAYS + 1` days old, and asserts that deleting the first fails and the second succeeds. Update `Cargo.lock` by hand (no cargo here).
  Commit: `refactor(proto): audit retention floor in the audit crate`
  Done when: `git grep -q 'the_trigger_floor_matches_the_retention_floor' -- crates/tetera-audit/src/tests.rs && ! git grep -q 'MIN_RETENTION_DAYS: u32 = 7' -- crates`, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and the sum is smaller.
  Risk: `tetera-audit` had no `tetera-proto` dependency; `tetera-proto` must not depend on `tetera-audit` (it does not).
  Escalate if: adding the dependency makes a cycle or pulls in the `axum` feature: ASK USER (an ADR is needed only for a new dependency outside the workspace, which this is not).

- [ ] 7. One generation timeout range (C1.2)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`settings::MIN_GENERATION_TIMEOUT_SECS` = 30, `settings::MAX_GENERATION_TIMEOUT_SECS` = 3600)
    - Modify: `services/server/src/snapshot.rs`
    - Modify: `services/admin/src/constants.rs`
  Change: both read the range from `settings`; the default stays `DEFAULT_GENERATION_TIMEOUT_SECS` in `crates/tetera-proto/src/lib.rs` (moved by C2.8c).
  Commit: `refactor(proto): generation timeout bounds in one place`
  Done when: `! git grep -nE 'GENERATION_TIMEOUT_SECS: u32 = [0-9]' -- services`, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and the sum is smaller.
  Risk: none beyond the value moving.
  Escalate if: the two ranges differ before the step: ASK USER which one is right.

- [ ] 8. One history turns maximum (C1.3)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`settings::MAX_HISTORY_TURNS` = 1000)
    - Modify: `services/server/src/snapshot.rs`
    - Modify: `services/admin/src/constants.rs`
  Change: both read the maximum from `settings`. After C1.1a, C1.2 and this step no counted literal is left in `snapshot.rs`.
  Commit: `refactor(proto): history turns maximum in one place`
  Done when: `! git grep -nE 'MAX_HISTORY_TURNS: u32 = [0-9]' -- services`, and with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` (`services/server/src/snapshot.rs` leaves the baseline).
  Risk: `snapshot.rs` has other literals (display bounds 300, 4000, 120, 1000 inline); they are not counted and stay for C2.1.
  Escalate if: the file keeps a counted literal after the three steps: ASK USER.

- [ ] 9. One query length (C1.4)
  Files:
    - Modify: `services/server/src/client_api.rs` (the `> 200` check and its message, line 219)
    - Modify: `services/mcp-gateway/src/search.rs` (`MAX_QUERY_CHARS`)
    - Modify: `crates/tetera-proto/src/quick_search.rs`
  Change: `quick_search::MAX_QUERY_CHARS` (200, in `constants.rs` since C1.0b) is the single value. `client_api.rs` compares with `MAX_QUERY_CHARS as usize` and formats it into the message ("A search can be at most {MAX_QUERY_CHARS} characters."). `search.rs` drops its local constant and uses `MAX_QUERY_CHARS as usize`. The proto module's `DEFAULT_QUERY_CHARS` stays.
  Commit: `refactor(proto): query length in one place`
  Done when: `! git grep -nE 'const MAX_QUERY_CHARS: usize|count\(\) > 200' -- services` and `git grep -l 'MAX_QUERY_CHARS' -- services/server/src/client_api.rs services/mcp-gateway/src/search.rs | wc -l` prints 2, and with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` (`services/mcp-gateway/src/search.rs` leaves the baseline).
  Risk: the doc comment in `search.rs` says "at most 200 characters"; it is a comment, so leave it or say "the query limit".
  Escalate if: `search.rs` keeps another counted literal and does not leave the baseline: ASK USER.

- [ ] 10. One pairing code lifetime (C1.5)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`server::PAIR_CODE_TTL_SECS` = 600)
    - Modify: `services/server/src/auth.rs` (`CLIENT_PAIR_CODE_TTL_SECS`)
    - Modify: `services/admin/src/constants.rs` (`PAIR_CODE_TTL_SECS`)
  Change: both services read `tetera_proto::constants::server::PAIR_CODE_TTL_SECS`. `auth.rs` keeps its name as `pub use tetera_proto::constants::server::PAIR_CODE_TTL_SECS as CLIENT_PAIR_CODE_TTL_SECS;` so `client_api.rs` does not change. The admin keeps its name, as a re-export, because `services/admin/src/ui/app.js` reads the key `PAIR_CODE_TTL_SECS` from the constants JSON.
  Commit: `refactor(proto): pairing code TTL in one place`
  Done when: `! git grep -nE 'PAIR_CODE_TTL_SECS: i64 = ' -- services` and `git grep -l 'constants::server::PAIR_CODE_TTL_SECS' -- services/server/src/auth.rs services/admin/src/constants.rs | wc -l` prints 2, and `scripts/check-constants.sh` exits 0. The baseline cannot shrink: both old values were written `10 * 60`, which the check does not count, so `git diff --quiet -- scripts/constants-baseline.txt` exits 0.
  Risk: none beyond the value moving.
  Escalate if: the two TTLs differ: ASK USER.

- [ ] 11. One passphrase minimum, in every message (C1.6)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`service::MIN_PASSPHRASE_CHARS` = 20)
    - Modify: `crates/tetera-service/src/backup.rs` (the constant and the `TooShort` text, line 40)
    - Modify: `services/admin/src/constants.rs`
    - Modify: `services/admin/src/admin_api.rs` (the two `TooShort` messages, lines 800 and 997)
    - Modify: `services/admin/src/backup_key.rs` (the two messages, lines 87 and 105)
  Change: the minimum is one constant in `service`; `backup.rs` and the admin constants re-export it. Each message formats it in: `bad(&format!("The passphrase must be at least {MIN_PASSPHRASE_CHARS} characters."))`; `Error::TooShort` in `backup.rs` writes its text with `write!`. The wording stays the same, so no test changes.
  Commit: `refactor(proto): passphrase minimum in one place`
  Done when: `! git grep -n 'at least 20 characters' -- services crates`, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and the sum is smaller (`crates/tetera-service/src/backup.rs` drops by one).
  Risk: `Display for Error` returns `&str` today; `write!` is needed for the format, so keep the other arms as `f.write_str`.
  Escalate if: a test compares the whole message with a different spelling: ASK USER.

- [ ] 12. One sealed payload cap (C1.7)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`service::MAX_PAYLOAD_BYTES` = `256 * 1024`)
    - Modify: `services/server/src/generation.rs` (line 487)
    - Modify: `services/model-gateway/src/lib.rs` (line 57)
  Change: both services read `tetera_proto::constants::service::MAX_PAYLOAD_BYTES`. Each keeps its old name as a `pub use ... ;` re-export, because `services/server/src/quick_search.rs` uses `crate::generation::MAX_PAYLOAD_BYTES` and `services/model-gateway/src/decide.rs` imports it from the crate root; no caller changes. `MAX_ERROR_PAYLOAD_BYTES` (4096) in the model-gateway stays for C2.3a.
  Commit: `refactor(proto): sealed payload cap in one place`
  Done when: `! git grep -nE 'MAX_PAYLOAD_BYTES: usize = ' -- services` and `git grep -l 'constants::service::MAX_PAYLOAD_BYTES' -- services | wc -l` prints 2, and `scripts/check-constants.sh` exits 0. The baseline cannot shrink: the old value was written `256 * 1024`, which the check does not count, so `git diff --quiet -- scripts/constants-baseline.txt` exits 0.
  Risk: none beyond the value moving.
  Escalate if: the two caps differ: ASK USER.

- [ ] 13. Display bounds in the admin constants only (C1.8)
  Files:
    - Modify: `services/admin/src/admin_api/settings.rs` (`check_display`, lines 138 to 150)
    - Modify: `services/admin/src/constants.rs` (the display bound rows already exist, lines 63 to 70)
  Change: `check_display` reads `MIN_DISPLAY_WIDTH_PX`, `MAX_DISPLAY_WIDTH_PX`, `MIN_DISPLAY_MAX_HEIGHT_PX`, `MAX_DISPLAY_MAX_HEIGHT_PX`, `MIN_DISPLAY_HISTORY_WIDTH_PX`, `MAX_DISPLAY_HISTORY_WIDTH_PX`, `MIN_DISPLAY_TOP_PERCENT` and `MAX_DISPLAY_TOP_PERCENT` instead of the inline 300, 4000, 200, 4000, 120, 1000, 0.0 and 0.8, and formats them into its two messages ("Width must be {a}-{b}, ..."). The messages read the same as before. `services/server/src/snapshot.rs` repeats the same inline bounds in its own `check_display`; it is left for C2.1b, which puts them in the shared file.
  Commit: `refactor(admin): display bounds in constants only`
  Done when: `! git grep -nE 'in_range\(d\.(width|max_height|history_width), [0-9]|\(0\.0\.\.=0\.8\)' -- services/admin/src/admin_api/settings.rs && scripts/check-constants.sh` exits 0. The baseline cannot shrink: the literals are inline, not in a `const`, so `git diff --quiet -- scripts/constants-baseline.txt` exits 0.
  Risk: `f64` bounds in a range: keep `(MIN..=MAX).contains(&d.top_percent)`.
  Escalate if: the page shows different bounds (`display_width_px` in `services/admin/src/constants.rs` already reads the same rows; a mismatch means the page was wrong before): ASK USER.

- [ ] 14. Backup keep bounds in the admin constants only (C1.9)
  Files:
    - Modify: `services/admin/src/backup_schedule.rs` (`put_schedule`, lines 555 to 560)
    - Modify: `services/admin/src/constants.rs` (the four backup keep bounds, lines 191 to 194)
  Change: `put_schedule` checks `(MIN_BACKUP_KEEP_FILES..=MAX_BACKUP_KEEP_FILES)` and `(MIN_BACKUP_KEEP_DAYS..=MAX_BACKUP_KEEP_DAYS)` (as `i64` casts) instead of `1..=365` and `1..=3650`, and formats them into the two messages. The `CHECK (keep_files BETWEEN 1 AND 365)` in `services/admin/src/db.rs` is a migration and is never edited; a test asserts it matches `MAX_BACKUP_KEEP_FILES` (`backup_schedule.rs` or `db.rs` tests, next to the one on the migration).
  Commit: `refactor(admin): backup keep bounds in constants only`
  Done when: `! git grep -nE 'contains\(&l\.keep_(files|days)\)' -- services/admin/src/backup_schedule.rs | grep -E '[0-9]{3}'` exits 0 and `git grep -q 'MAX_BACKUP_KEEP_FILES' -- services/admin/src/backup_schedule.rs`, and `scripts/check-constants.sh` exits 0. The baseline cannot shrink: the literals are inline, so `git diff --quiet -- scripts/constants-baseline.txt` exits 0.
  Risk: the first `1` bound is `MIN_BACKUP_KEEP_*`, which is 1 for both; the message text must keep reading "between 1 and 365".
  Escalate if: the migration's 365 and the constant differ: ASK USER.

- [ ] 15. Lockout constants in the admin constants only (C1.10)
  Files:
    - Modify: `services/admin/src/constants.rs` (`MAX_WRONG_PASSPHRASES`, `PASSPHRASE_WINDOW_SECS`, `FAILURE_WINDOW_SECS`)
    - Modify: `services/admin/src/auth.rs` (`FAILURE_WINDOW_SECS`, line 12)
    - Modify: `services/admin/src/audit_key.rs` (`MAX_WRONG`, `WINDOW_SECS`, `LOCKOUT_SECS`, lines 133 to 135)
  Change: `MAX_FAILURES` and `LOCKOUT_SECS` already live in `constants.rs`; `auth.rs` re-exports them. Move `FAILURE_WINDOW_SECS` (15 min) there as well, and give the passphrase lockout its own constants `MAX_WRONG_PASSPHRASES` (5) and `PASSPHRASE_WINDOW_SECS` (15 min). `audit_key.rs` drops its three local items and re-exports `MAX_WRONG_PASSPHRASES as MAX_WRONG`, `PASSPHRASE_WINDOW_SECS as WINDOW_SECS` and `LOCKOUT_SECS`, so its tests and `Limiter` keep their names. The two lockouts stay separate (a wrong passphrase must not lock the sign-in, and the reverse); only the numbers are shared. Do not merge the login and passphrase values into one constant: the passphrase limit is its own named constant.
  Commit: `refactor(admin): sign-in and passphrase lockout in constants only`
  Done when: `! git grep -nE 'pub const (MAX_WRONG|WINDOW_SECS|LOCKOUT_SECS|FAILURE_WINDOW_SECS): ' -- services/admin/src/auth.rs services/admin/src/audit_key.rs`, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and the sum is smaller (`audit_key.rs` drops by one; its test `PASS` stays).
  Risk: `services/admin/tests/service.rs` and `admin_auth.rs` use `auth::MAX_FAILURES`, `auth::LOCKOUT_SECS` and `auth::FAILURE_WINDOW_SECS`; the re-exports keep them.
  Escalate if: a test uses a name this step removes: keep the name as a re-export; if that is not possible, ASK USER.

- [ ] 16. One trace page cap (C1.11)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`auditor::DEFAULT_TRACE_LIMIT` = 50, `auditor::MAX_TRACE_LIMIT` = 200)
    - Modify: `crates/tetera-audit/src/lib.rs` (lines 387 and 388)
    - Modify: `services/admin/src/usage.rs` (`TRACES`, line 20)
  Change: `tetera-audit` re-exports both from `constants::auditor` (it depends on `tetera-proto` since C1.1b), and the admin's `usage.rs` drops `TRACES` and reads `tetera_proto::constants::auditor::MAX_TRACE_LIMIT`, in the `?limit=` query and in the `truncated` check.
  Commit: `refactor(proto): trace page cap in one place`
  Done when: `! git grep -nE 'const TRACES|MAX_TRACE_LIMIT: usize = ' -- services crates` and `git grep -q 'MAX_TRACE_LIMIT' -- services/admin/src/usage.rs`, and with `s=$(awk '{t+=$1} END{print t}' scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and the sum is smaller.
  Risk: the admin's `usage.rs` needs `usize` and the shared constant is `usize`; keep the type.
  Escalate if: `tetera-audit` cannot depend on `tetera-proto` (C1.1b failed): ASK USER.

- [ ] 17. One auditor URL default (C1.12)
  Files:
    - Modify: `crates/tetera-proto/src/constants.rs` (`links::AUDITOR_URL`, the auditor URL default)
    - Modify: `services/server/src/main.rs` (line 139)
    - Modify: `services/model-gateway/src/main.rs` (line 31)
    - Modify: `services/mcp-gateway/src/main.rs` (line 25)
    - Modify: `services/alerter/src/main.rs` (line 31)
    - Modify: `services/admin/src/auditor_link.rs` (lines 21 and 23)
  Change: the five services read `tetera_proto::constants::links::AUDITOR_URL` as the default of `TETERA_AUDIT_API_URL`. The doc comment in `auditor_link.rs` says "default `AUDITOR_URL`". Budget percentages are not touched here; each keeps its own named constant (see Context).
  Commit: `refactor(proto): auditor URL default in one place`
  Done when: `git grep -l 'http://auditor:8083' -- crates services ':!services/*/tests'` prints only `crates/tetera-proto/src/constants.rs`, and `git grep -l 'links::AUDITOR_URL' -- services | wc -l` prints 5, and `scripts/check-constants.sh` exits 0. The baseline cannot shrink: the literals are inline in function calls, so `git diff --quiet -- scripts/constants-baseline.txt` exits 0.
  Risk: `services/alerter/Cargo.toml` and the others already depend on `tetera-proto`; check `services/mcp-gateway/Cargo.toml` too (it does, via the `tetera-proto` line).
  Escalate if: one service's default differs from `http://auditor:8083`: ASK USER.

- [ ] 18. Server literals, part 1 (C2.1a)
  Files:
    - Modify: `services/server/src/audit.rs`
    - Modify: `services/server/src/auth.rs` (`MAX_OPEN_CLIENT_PAIR_CODES`)
    - Modify: `services/server/src/backup.rs`
    - Modify: `services/server/src/db.rs`
    - Modify: `services/server/src/gateway.rs`
  Change: move each counted literal (a `const` or `static` holding a number, string or array, and `Duration::from_*(<number>)`) of these files into the `server` module of `crates/tetera-proto/src/constants.rs`, value for value, with a `DEFAULT_*`/`MIN_*`/`MAX_*` name only when the admin may change it. Mechanical, no logic. A protocol fact keeps `// fixed: <why>`. A literal inside a `#[cfg(test)]` module of these files counts too; give a test-only value a `// fixed: test timing` line or read a constant. List the lines to move with `git grep -nE '^\s*(pub(\([a-z]+\))? )?(const|static) \w+: |Duration::from_\w+\([0-9]' -- <file>` (the check itself prints only per-file counts).
  Commit: `refactor(server): server literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before (re-count; plan 01 changed it), `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, `[ "$(wc -l < scripts/constants-baseline.txt)" -lt "$n" ]` and `! grep -qE ' services/server/src/(audit|auth|backup|db|gateway)\.rs$' scripts/constants-baseline.txt`.
  Risk: a file the earlier steps already cleared is not in the baseline; skip it, and the grep above still holds.
  Escalate if: a value is a security parameter that must stay beside its code (file mode, key size): mark it `// fixed: <why>`, and if unsure ASK USER.

- [ ] 19. Server literals, part 2 (C2.1b)
  Files:
    - Modify: `services/server/src/generation.rs`
    - Modify: `services/server/src/import.rs`
    - Modify: `services/server/src/lib.rs`
    - Modify: `services/server/src/main.rs`
    - Modify: `services/server/src/space.rs`
  Change: as C2.1a. `generation.rs` is the largest (`MAX_QUEUED`, `FLUSH_BYTES`, `REPORT_CHUNK`, `FINISHED_RETENTION`, `FLUSH_EVERY`, the message strings `KILLED`, `PII_BLOCKED`, `MODEL_NOT_APPROVED`, `PAUSED`, `PROVIDER_FAILED`, `STOPPED`, `INTERRUPTED`, `NOT_RUN`, and its test timings). The message strings are user-visible text: they move word for word. `MAX_PAYLOAD_BYTES` was moved by C1.7.
  Commit: `refactor(server): server literals into the constants file (generation, lib, main)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/server/src/(generation|import|lib|main|space)\.rs$' scripts/constants-baseline.txt`.
  Risk: `pub(crate)` message constants are used by other modules; keep each name as a `pub use` in its old module.
  Escalate if: a message is matched by a test or by `docs/wire-contract.md` text: keep it byte for byte; if a move would change it, ASK USER.

- [ ] 20. Server literals, part 3 (C2.1c)
  Files:
    - Modify: `services/server/src/quick_search.rs`
    - Modify: `services/server/src/research.rs`
    - Modify: `services/server/src/testing.rs`
    - Modify: `services/server/src/testing/rig.rs`
    - Modify: `services/server/src/snapshot.rs` (the inline display bounds 300, 4000, 200, 120, 1000, 0.8 left by C1.8)
  Change: as C2.1a. The snapshot's inline display bounds read the `settings` display constants (add `MIN/MAX_DISPLAY_*` to `settings` in `crates/tetera-proto/src/constants.rs`, with the same values as `services/admin/src/constants.rs`, which re-exports them as in C1.1a), so the admin's `check_display` and the server's use one set.
  Commit: `refactor(server): server literals into the constants file (search, research, rig)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, `! grep -q ' services/server/src/' scripts/constants-baseline.txt` (the server is clean) and `! git grep -nE 'in_range\(d\.(width|max_height|history_width), [0-9]' -- services/server/src/snapshot.rs`.
  Risk: `testing.rs` and `testing/rig.rs` are the test rig, built only with the `test-rig` feature; a changed name breaks `services/server/tests/` on CI, so keep each name.
  Escalate if: `services/server/src/` still has a baselined file after the step: list it and ASK USER.

- [ ] 21. Admin literals, part 1 (C2.2a)
  Files:
    - Modify: `services/admin/src/actions.rs`
    - Modify: `services/admin/src/admin_api.rs`
    - Modify: `services/admin/src/alerter_link.rs`
    - Modify: `services/admin/src/api_key.rs`
    - Modify: `services/admin/src/audit_key.rs`
  Change: as C2.1a, for the admin: the values go to `services/admin/src/constants.rs`. A value another service also reads goes to the proto file instead. If plan 01 already removed a file from the list, skip it.
  Commit: `refactor(admin): admin literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(actions|admin_api|alerter_link|api_key|audit_key)\.rs$' scripts/constants-baseline.txt`.
  Risk: `constants.rs` also builds the JSON the admin page reads (`json()`); a new constant is not added to the JSON unless the page needs it, and the test `the_json_holds_every_constant` lists the JSON keys, so a constant added to the JSON needs its key there.
  Escalate if: a literal is an audit action name pair that `services/admin/tests/actions.rs` checks: keep it as is and ASK USER.

- [ ] 22. Admin literals, part 2 (C2.2b)
  Files:
    - Modify: `services/admin/src/auditor_link.rs`
    - Modify: `services/admin/src/backup_bundle.rs`
    - Modify: `services/admin/src/backup_schedule.rs`
    - Modify: `services/admin/src/budget_watch.rs`
    - Modify: `services/admin/src/caddy.rs`
  Change: as C2.2a. `budget_watch.rs` `THRESHOLDS` (80 and 100) becomes `BUDGET_THRESHOLDS_PERCENT` in `services/admin/src/constants.rs`: do not merge it with the task-cap or alerter percentages (see Context). `backup_schedule.rs` keeps its file-name strings (`PREFIX`, `SUFFIX`, `PARTIAL`, `PROBE`) as named constants with the same text.
  Commit: `refactor(admin): admin literals into the constants file (backup, budget, caddy)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(auditor_link|backup_bundle|backup_schedule|budget_watch|caddy)\.rs$' scripts/constants-baseline.txt`.
  Risk: `caddy.rs` writes config text; a string moved word for word must not change a space.
  Escalate if: the percentages look like one fact with `tetera-proto/src/alerter.rs`: do not merge; ASK USER.

- [ ] 23. Admin literals, part 3 (C2.2c)
  Files:
    - Modify: `services/admin/src/catalog.rs`
    - Modify: `services/admin/src/db.rs`
    - Modify: `services/admin/src/egress_link.rs`
    - Modify: `services/admin/src/gateway_link.rs`
    - Modify: `services/admin/src/lib.rs`
  Change: as C2.2a. `db.rs` migrations are never edited; only a Rust `const` or `Duration` there moves.
  Commit: `refactor(admin): admin literals into the constants file (catalog, db, links, lib)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(catalog|db|egress_link|gateway_link|lib)\.rs$' scripts/constants-baseline.txt`.
  Risk: `egress_link.rs` held `SEARXNG_*` uses before plan 01; they are gone now. If any remain, plan 01 is not finished: stop.
  Escalate if: a `SEARXNG_` or `CPA_` name is still in the file: ASK USER.

- [ ] 24. Admin literals, part 4 (C2.2d)
  Files:
    - Modify: `services/admin/src/limits.rs`
    - Modify: `services/admin/src/link_client.rs`
    - Modify: `services/admin/src/mcp_link.rs`
    - Modify: `services/admin/src/notify.rs`
    - Modify: `services/admin/src/pages.rs`
  Change: as C2.2a. `limits.rs` is the LIMITS table: a row's numbers already read constants; only a stray literal moves.
  Commit: `refactor(admin): admin literals into the constants file (limits, links, notify, pages)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(limits|link_client|mcp_link|notify|pages)\.rs$' scripts/constants-baseline.txt`.
  Risk: the LIMITS invariant test (`min <= default <= max`) must still pass on CI.
  Escalate if: a row's default is not between its bounds after the move: ASK USER.

- [ ] 25. Admin literals, part 5 (C2.2e)
  Files:
    - Modify: `services/admin/src/privacy.rs`
    - Modify: `services/admin/src/reference.rs`
    - Modify: `services/admin/src/restore.rs`
    - Modify: `services/admin/src/roles.rs`
    - Modify: `services/admin/src/sealed.rs`
  Change: as C2.2a. `reference.rs` paths under `docs/reference` stay in step with `REFERENCE_ROOT` in `constants.rs` (`scripts/check-reference.sh` reads that file).
  Commit: `refactor(admin): admin literals into the constants file (privacy, reference, restore, roles, sealed)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(privacy|reference|restore|roles|sealed)\.rs$' scripts/constants-baseline.txt`.
  Risk: `scripts/check-reference.sh` parses `services/admin/src/constants.rs` (`HELP_TOPICS`); do not reformat those lines.
  Escalate if: `scripts/check-docs.sh` fails after the move: ASK USER.

- [ ] 26. Admin literals, part 6 (C2.2f)
  Files:
    - Modify: `services/admin/src/secrets.rs`
    - Modify: `services/admin/src/self_cert.rs`
    - Modify: `services/admin/src/server_link.rs`
    - Modify: `services/admin/src/services.rs`
    - Modify: `services/admin/src/usage.rs`
  Change: as C2.2a. `usage.rs` `MAX_DAYS`, `DEFAULT_DAYS` and `ROLES` move; `TRACES` was moved by C1.11. `self_cert.rs` key sizes and validity periods that are security parameters stay with `// fixed: <why>`.
  Commit: `refactor(admin): admin literals into the constants file (secrets, certs, links, services, usage)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/admin/src/(secrets|self_cert|server_link|services|usage)\.rs$' scripts/constants-baseline.txt`.
  Risk: the Docker-free service list in `services.rs` is user-visible; keep it word for word.
  Escalate if: a certificate lifetime must stay fixed: mark it `// fixed: <why>`, and if unsure ASK USER.

- [ ] 27. Admin literals, part 7: the web file and the build scripts (C2.2g)
  Files:
    - Modify: `services/admin/src/web.rs`
    - Modify: `services/admin/build.rs`
    - Modify: `services/admin/build_render.rs`
  Change: `web.rs` as C2.2a. The two build files (`ROOT` in `build.rs`; `SOURCE_MARK`, `LIVE_DIR`, `LIVE_HOLE`, `NEW_TAB`, `NEW_TAB_HINT` in `build_render.rs`) are compiled before the crate, so they cannot read its constants. Give each a `// fixed: build script, runs before the crate and cannot read its constants` line.
  Commit: `refactor(admin): admin literals into the constants file (web, build scripts)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -q ' services/admin/' scripts/constants-baseline.txt` (the admin is clean).
  Risk: whether a `// fixed:` is allowed for a build-script constant is an owner decision (rule: a protocol fact or security parameter only).
  Escalate if: the owner wants the build strings elsewhere: ASK USER. Also if a baselined admin file remains: list it.

- [ ] 28. Model-gateway literals, part 1 (C2.3a)
  Files:
    - Modify: `services/model-gateway/src/approval.rs`
    - Modify: `services/model-gateway/src/canary.rs`
    - Modify: `services/model-gateway/src/decide.rs`
    - Modify: `services/model-gateway/src/lib.rs`
    - Modify: `services/model-gateway/src/llm.rs`
  Change: as C2.1a, into the `model_gateway` module of `crates/tetera-proto/src/constants.rs` (`DEFAULT_PORT`, `MAX_KEY_CHARS`, `MAX_MODEL_CHARS`, `MAX_RETRIES`, `RETRY_BACKOFF`, `MAX_ERROR_PAYLOAD_BYTES`, `STALE_TURN_GRACE` and the inline `Duration::from_*` calls). `RETRY_BACKOFF` stays an array of `Duration`s built from named second and millisecond constants. Keep each old name in `lib.rs` as a re-export: `services/model-gateway/tests/` and `services/server/src/testing/rig.rs` may use them.
  Commit: `refactor(model-gateway): model-gateway literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/model-gateway/src/(approval|canary|decide|lib|llm)\.rs$' scripts/constants-baseline.txt`.
  Risk: `llm.rs` also holds `no_proxy("cpa")` before plan 01 and not after; if it is still there, plan 01 is not finished.
  Escalate if: a `cpa` string remains: ASK USER.

- [ ] 29. Model-gateway literals, part 2, with the task-cap percentages (C2.3b)
  Files:
    - Modify: `services/model-gateway/src/models.rs`
    - Modify: `services/model-gateway/src/pii.rs`
    - Modify: `services/model-gateway/src/provider_test.rs`
    - Modify: `services/model-gateway/src/task.rs`
    - Modify: `services/model-gateway/src/usage.rs`
  Change: as C2.3a. In `task.rs`, the 75 and 90 (inline in `add_tokens`) get their own constants `TASK_CAP_WARNING_PERCENT` and `TASK_CAP_CRITICAL_PERCENT` in `model_gateway`; they are not merged with the budget percentages of the admin or the alerter.
  Commit: `refactor(model-gateway): model-gateway literals into the constants file (models, pii, task, usage)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, `! grep -q ' services/model-gateway/' scripts/constants-baseline.txt` and `git grep -q 'TASK_CAP_WARNING_PERCENT' -- services/model-gateway/src/task.rs`.
  Risk: `task.rs` test names say `over_75` and `over_90`; leave the names.
  Escalate if: a test asserts a percent by value: ASK USER.

- [ ] 30. MCP front literals (C2.4)
  Files:
    - Modify: `services/mcp-gateway/src/fetch.rs`
    - Modify: `services/mcp-gateway/src/lib.rs`
    - Modify: `services/mcp-gateway/src/search.rs`
  Change: as C2.1a, into `constants::mcp::front` of the shared proto file (the front's own `constants.rs` was folded in by C1.0d). Plan 01 rewrote `search.rs` (providers, `provider_calls`); re-read it before moving anything.
  Commit: `refactor(proto): mcp-gateway literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before (the count may already be lower if C1.4 cleared `search.rs`), `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0 and `! grep -q ' services/mcp-gateway/' scripts/constants-baseline.txt`. If no front file is left in the baseline when the step starts, the step is done: `[ "$n" -eq "$(wc -l < scripts/constants-baseline.txt)" ]` and the grep above still holds.
  Risk: none beyond the value moving.
  Escalate if: a front file is missing from `services/mcp-gateway/src/` (plan 01 renamed it): correct the path and note it in the commit body.

- [ ] 31. Auditor literals (C2.5a)
  Files:
    - Modify: `services/auditor/src/alert_link.rs`
    - Modify: `services/auditor/src/disk.rs`
    - Modify: `services/auditor/src/ingest.rs`
    - Modify: `services/auditor/src/lib.rs` (`DEFAULT_PORT`, `DEFAULT_RETENTION_DAYS`, `RETENTION_KEY`, the route tables)
    - Modify: `services/auditor/src/main.rs`
  Change: as C2.1a, into the `auditor` module of `crates/tetera-proto/src/constants.rs`. Keep `DEFAULT_PORT` and `DEFAULT_RETENTION_DAYS` as re-exports in `lib.rs` (`main.rs` imports `DEFAULT_PORT`). The route tables `SERVICE_APPEND` and `ALERTER_APPEND` are arrays of route tuples, i.e. protocol facts: mark them `// fixed: the routes each link may call (ADR 0010)`. The link name `LINK` in `alert_link.rs` reads `links::AUDITOR_ALERTER` (C1.0d).
  Commit: `refactor(auditor): auditor literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/auditor/src/(alert_link|disk|ingest|lib|main)\.rs$' scripts/constants-baseline.txt`.
  Risk: the auditor is audit code: a changed value is a security change. No value may change.
  Escalate if: any value would change, or a route table needs a different rule: ASK USER.

- [ ] 32. Auditor rules and the audit crate (C2.5b)
  Files:
    - Modify: `services/auditor/src/rules.rs`
    - Modify: `crates/tetera-audit/src/chain.rs`
    - Modify: `crates/tetera-audit/src/lib.rs` (`APPLICATION_ID`, `MIGRATIONS`, `MAX_BATCH`)
    - Modify: `crates/tetera-audit/src/tests.rs`
  Change: as C2.1a. `APPLICATION_ID` (`0x4144_4954`), the hash-chain genesis in `chain.rs` and the `MIGRATIONS` SQL are protocol facts or append-only: they stay with `// fixed: <why>` (the on-disk format identity, the hash chain start, migrations are never edited). `MAX_BATCH` moves to `auditor`. In `tests.rs` the inline `Duration::from_millis(N)` calls take `// fixed: test timing` or a constant.
  Commit: `refactor(auditor): audit crate literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' (services/auditor|crates/tetera-audit)/' scripts/constants-baseline.txt`.
  Risk: `// fixed:` on a `MIGRATIONS` array: it is a counted array literal; the marker line goes right above it.
  Escalate if: a `// fixed:` would be the only way to clear many lines: ASK USER.

- [ ] 33. Alerter literals, part 1 (C2.6a)
  Files:
    - Modify: `services/alerter/src/deliver/ntfy.rs`
    - Modify: `services/alerter/src/deliver/smtp.rs`
    - Modify: `services/alerter/src/ledger.rs`
    - Modify: `services/alerter/src/lib.rs`
    - Modify: `services/alerter/src/limits.rs`
  Change: as C2.1a, into the `alerter` module of `crates/tetera-proto/src/constants.rs`.
  Commit: `refactor(alerter): alerter literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' services/alerter/src/(deliver/ntfy|deliver/smtp|ledger|lib|limits)\.rs$' scripts/constants-baseline.txt`.
  Risk: alert limits are in `limits.rs`; the same numbers appear in the admin's LIMITS table; keep one source.
  Escalate if: a limit has two different values in the alerter and the admin: ASK USER.

- [ ] 34. Alerter releases, and the alerter's budget percentages in the proto crate (C2.6b)
  Files:
    - Modify: `services/alerter/src/releases.rs`
    - Modify: `crates/tetera-proto/src/alerter.rs` (the `ALL` and `ALL_FIELDS` arrays, and the percent values 75, 80, 90, 100)
  Change: `releases.rs` as C2.1a. In `alerter.rs` the percent values (`matches!(p, 75 | 80 | 90 | 100)` and `Some(90)`) get named constants in `constants::alerter`: `BUDGET_WARNING_PERCENT` (80), `BUDGET_CRITICAL_PERCENT` (100), `TASK_CAP_WARNING_PERCENT` (75), `TASK_CAP_CRITICAL_PERCENT` (90). They are not merged with the constants of `budget_watch.rs` or `task.rs`; each owner keeps its own named constant (open owner decision). `ALL` (19 kinds) and `ALL_FIELDS` are lists of enum arms, i.e. protocol facts: `// fixed: every event kind, in wire order (docs/wire-contract.md)`.
  Commit: `refactor(alerter): alerter literals and percentages into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, `! grep -qE ' (services/alerter/|crates/tetera-proto/src/alerter\.rs$)' scripts/constants-baseline.txt` and `git grep -q 'BUDGET_WARNING_PERCENT' -- crates/tetera-proto/src/alerter.rs`.
  Risk: the percent set in the alerter is checked by tests (`cap(75, ...)`); the values do not change.
  Escalate if: the owner has decided the budget split since this plan was written: follow the decision, and if it is not in an ADR, ASK USER.

- [ ] 35. Verify the supervisor crate and its baseline lines are gone (C2.7)
  Files:
    - Modify: `scripts/constants-baseline.txt` (only if a `services/cpa-supervisor` line is left)
  Change: plan 01 deletes `services/cpa-supervisor/` (and its line in the baseline), so the old step's work does not exist. Check that `scripts/constants-baseline.txt` has no `services/cpa-supervisor` line and that the directory is gone. If plan 01 left a line, delete it. Nothing else changes; no code moves. At HEAD the baseline held `8 services/cpa-supervisor/src/lib.rs`.
  Commit: `refactor(proto): drop the cpa-supervisor baseline lines`
  Done when: `! grep -q 'cpa-supervisor' scripts/constants-baseline.txt && test ! -e services/cpa-supervisor` exits 0, and `scripts/check-constants.sh` exits 0. If no line had to be removed, the baseline file is unchanged (`git diff --quiet -- scripts/constants-baseline.txt`).
  Risk: none.
  Escalate if: `services/cpa-supervisor` still exists: plan 01 is not finished; stop and ASK USER.

- [ ] 36. Proto crate leftovers (C2.8a)
  Files:
    - Modify: `crates/tetera-proto/src/lib.rs` (`DEFAULT_GENERATION_TIMEOUT_SECS` and the other counted literals)
    - Modify: `crates/tetera-proto/src/paths.rs`
    - Modify: `crates/tetera-proto/src/problem.rs`
    - Modify: `crates/tetera-proto/src/constants.rs`
  Change: as C2.1a for the files the earlier steps left in the baseline: `lib.rs` (`DEFAULT_GENERATION_TIMEOUT_SECS` = 300 moves to `settings`; the old name is re-exported), `paths.rs` (the file and directory names the services share move to `service`) and `problem.rs`. A leftover counted literal in `mcp.rs`, `quick_search.rs`, `research.rs`, `audit.rs`, `pii.rs`, `links.rs`, `egress.rs` or `alerter.rs` is moved here too. Wire facts (the `problem+json` type URIs, the error code strings) stay with `// fixed: wire contract (docs/wire-contract.md)`.
  Commit: `refactor(proto): proto crate literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -q ' crates/tetera-proto/' scripts/constants-baseline.txt`.
  Risk: error code strings are part of `/api/client/v1` after 1.0: never rename or remove one; this step only moves or marks them.
  Escalate if: a string is part of the published contract and would need a name that differs from its value: ASK USER.

- [ ] 37. Service crate literals, part 1 (C2.8b)
  Files:
    - Modify: `crates/tetera-service/src/alert_client.rs`
    - Modify: `crates/tetera-service/src/approval.rs`
    - Modify: `crates/tetera-service/src/audit_client.rs`
    - Modify: `crates/tetera-service/src/backup.rs` (`WORK_FACTOR`, `MAX_WORK_FACTOR`, `MANIFEST_FILE`, `KEY_FILE`, `BUNDLE_FORMAT`)
    - Modify: `crates/tetera-service/src/boot.rs`
  Change: as C2.1a, into the `service` module of `crates/tetera-proto/src/constants.rs`. `WORK_FACTOR` and `MAX_WORK_FACTOR` are age key-derivation parameters (security): `// fixed: audit and backup key derivation cost (ADR 0013)`. `BUNDLE_FORMAT` is a protocol fact: `// fixed: backup bundle format version`. `MANIFEST_FILE` and `KEY_FILE` are names of files in a bundle: `// fixed: names inside a backup bundle`.
  Commit: `refactor(proto): service crate literals into the constants file (clients, backup)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -qE ' crates/tetera-service/src/(alert_client|approval|audit_client|backup|boot)\.rs$' scripts/constants-baseline.txt`.
  Risk: the backup format is in a published bundle; no value may change.
  Escalate if: moving a value would change a backup bundle byte: ASK USER.

- [ ] 38. Service crate literals, part 2 (C2.8c)
  Files:
    - Modify: `crates/tetera-service/src/lib.rs`
    - Modify: `crates/tetera-service/src/links.rs`
    - Modify: `crates/tetera-service/src/pii.rs`
    - Modify: `crates/tetera-service/src/restart.rs`
    - Modify: `crates/tetera-service/src/restart_loop.rs`
  Change: as C2.8b. `restart.rs` is the largest (16): its timings go to `service` with `DEFAULT_*` names.
  Commit: `refactor(proto): service crate literals into the constants file (lib, links, pii, restart)`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -q ' crates/tetera-service/' scripts/constants-baseline.txt`.
  Risk: `restart.rs` timings are tuned for the restart loop test; keep the values.
  Escalate if: a baselined file remains in `crates/tetera-service/src/`: list it and ASK USER.

- [ ] 39. Bootstrap literals (C2.8d)
  Files:
    - Modify: `services/bootstrap/src/cli.rs`
    - Modify: `services/bootstrap/src/links.rs`
    - Modify: `services/bootstrap/src/write.rs`
  Change: as C2.1a, into the `links` and `service` modules of the proto file (`bootstrap` already depends on `tetera-proto`). File modes and token sizes stay with `// fixed: <why>`.
  Commit: `refactor(proto): bootstrap literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -q ' services/bootstrap/' scripts/constants-baseline.txt`.
  Risk: `bootstrap` writes the link token hashes; a changed name changes a file path on a volume.
  Escalate if: a literal is a volume path: keep it and ASK USER.

- [ ] 40. Egress proxy literals (C2.8e)
  Files:
    - Modify: `services/egress-proxy/src/api.rs`
    - Modify: `services/egress-proxy/src/lib.rs`
    - Modify: `services/egress-proxy/src/proxy.rs`
  Change: as C2.1a, into the `egress` module of the proto file. Default ports 80 and 443 stay with `// fixed: default ports`.
  Commit: `refactor(proto): proxy literals into the constants file`
  Done when: with `n=$(wc -l < scripts/constants-baseline.txt)` recorded before, `scripts/check-constants.sh --update-baseline && scripts/check-constants.sh` exits 0, the line count is smaller than `n`, and `! grep -q ' services/egress-proxy/' scripts/constants-baseline.txt`.
  Risk: the proxy is on the egress path: a changed timeout is a behaviour change.
  Escalate if: any value would change: ASK USER.

- [ ] 41. Drop the baseline (C2.8f)
  Files:
    - Delete: `scripts/constants-baseline.txt`
    - Modify: `scripts/check-constants.sh` (no baseline: any violation fails)
    - Modify: `CONTRIBUTING.md` (the Constants convention)
  Change: `scripts/constants-baseline.txt` is empty by now (every earlier step cleared its files). Delete it. In `check-constants.sh`, remove the baseline logic: print every violation and exit 1 when there is one; drop `--update-baseline` and `EXEMPT_FILES` entries for deleted files (`services/mcp-gateway/src/constants.rs`). In `CONTRIBUTING.md`, say there are two constants files and no baseline. From now on the check fails on any new literal.
  Commit: `refactor(proto): drop the constants baseline`
  Done when: `test ! -e scripts/constants-baseline.txt && scripts/check-constants.sh` exits 0, and a fresh literal still fails: `printf 'const X: u32 = 7;\n' > crates/tetera-proto/src/zz_probe.rs; scripts/check-constants.sh; r=$?; rm crates/tetera-proto/src/zz_probe.rs; [ "$r" -eq 1 ]` exits 0. The baseline does not shrink here: it is deleted.
  Risk: the probe file must be removed in the same command, or the tree is dirty; do not `git add` it.
  Escalate if: the baseline is not empty when the step starts: a step above left a count; ASK USER.

## Out of scope
- Any value change: a step moves a number, it never changes it.
- Merging the budget percentages (`services/model-gateway/src/task.rs`, `services/admin/src/budget_watch.rs`, `crates/tetera-proto/src/alerter.rs`): each gets its own named constant; the final split is an open owner decision.
- `.github/`.
- The `services/cpa-supervisor` crate: plan 01 deletes it, and C2.7 only checks it is gone.
- UI tokens and components: plan 03.
