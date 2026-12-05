---
status: accepted
---
# 02. Constants in one place
Goal: TBD in step 8
Branch: agent/constants
Base: agent/extension-manifests

## Steps

## S3: constants

Branch `refactor/constants`. PR title `refactor(proto): two constants files and no literals outside them`.

- [ ] **C1.0** `refactor(proto): one constants file with re-exports` · worker
  Files: new `crates/tetera-proto/src/constants.rs`, `services/admin/src/constants.rs`, `services/mcp-gateway/src/constants.rs`, the `mcp.rs`, `quick_search.rs`, `research.rs`, `audit.rs`, `pii.rs` modules.
  Do: `crates/tetera-proto/src/constants.rs` holds every value a service other than the admin reads, and the default and bounds of every value the admin may change, one module per owner (`links`, `service`, `server`, `model_gateway`, `mcp`, `quick_search`, `research`, `auditor`, `alerter`, `egress`, `cpa_supervisor`, `settings`); each tunable has `DEFAULT_*`, plus `MIN_*`/`MAX_*` when the admin may change it. `services/admin/src/constants.rs` grows the admin's own values. `mcp-gateway/src/constants.rs` folds in and is deleted. No call-site changes: old modules re-export (`pub use crate::constants::mcp::*;`). Each `*Limits` struct stays in its module with `validate()`; only numbers move.
  Accept: `cargo test` passes; `scripts/check-constants.sh` baseline unchanged; no caller changes its value.

- [ ] **C1.1** `refactor(proto): audit retention bounds in one place` · worker
  Files: `services/server/src/snapshot.rs`, `services/admin/src/constants.rs`, `crates/tetera-audit/src/lib.rs`, `services/auditor/src/lib.rs`.
  Do: `settings::MIN/MAX_AUDIT_RETENTION_DAYS` (floor 7, cap 3650). The SQLite trigger keeps its 7; a test asserts it matches.
  Accept: the floor and cap read from one constant; the trigger still matches.

- [ ] **C1.2** `refactor(proto): generation timeout bounds in one place` · worker
  Files: `services/server/src/snapshot.rs`, `services/admin/src/constants.rs`.
  Do: `settings::` bounds 30..3600.
  Accept: both checks read the same constant.

- [ ] **C1.3** `refactor(proto): history turns maximum in one place` · worker
  Files: `services/server/src/snapshot.rs`, `services/admin/src/constants.rs`.
  Do: `settings::` max 1000.
  Accept: both checks read the same constant.

- [ ] **C1.4** `refactor(proto): query length in one place` · worker
  Files: `services/server/src/client_api.rs`, `services/mcp-gateway/src/search.rs`, `quick_search`.
  Do: `quick_search::MAX_QUERY_CHARS` (200), used by all three.
  Accept: the three checks read the same constant.

- [ ] **C1.5** `refactor(proto): pairing code TTL in one place` · worker
  Files: `services/server/src/auth.rs`, `services/admin/src/constants.rs`.
  Do: `server::PAIR_CODE_TTL_SECS` (600).
  Accept: both read the same constant.

- [ ] **C1.6** `refactor(proto): passphrase minimum in one place` · worker
  Files: `services/admin/src/constants.rs`, `crates/tetera-service/src/backup.rs`, four admin messages.
  Do: `service::MIN_PASSPHRASE_CHARS` (20); the messages format it in instead of a literal "20".
  Accept: no literal "20" remains in the messages.

- [ ] **C1.7** `refactor(proto): sealed payload cap in one place` · worker
  Files: `services/server/src/generation.rs`, `services/model-gateway/src/lib.rs`.
  Do: `service::MAX_PAYLOAD_BYTES` (256 KiB).
  Accept: both read the same constant.

- [ ] **C1.8** `refactor(admin): display bounds in constants only` · worker
  Files: `services/admin/src/admin_api/settings.rs`, `services/admin/src/constants.rs`.
  Do: move the display bounds to `constants.rs` only.
  Accept: the page renders the same bounds.

- [ ] **C1.9** `refactor(admin): backup keep bounds in constants only` · worker
  Files: `services/admin/src/backup_schedule.rs`, `services/admin/src/constants.rs`.
  Do: move the backup keep bounds to `constants.rs` only.
  Accept: the schedule reads the same bounds.

- [ ] **C1.10** `refactor(admin): sign-in and passphrase lockout in constants only` · worker
  Files: `services/admin/src/auth.rs`, `services/admin/src/audit_key.rs`.
  Do: `MAX_FAILURES` and `LOCKOUT_SECS` live in `constants.rs` only.
  Accept: the lockout reads the same constants.

- [ ] **C1.11** `refactor(proto): trace page cap in one place` · worker
  Files: `services/admin/src/usage.rs`, `crates/tetera-audit/src/lib.rs`.
  Do: `auditor::MAX_TRACE_LIMIT` (200).
  Accept: both read the same constant.

- [ ] **C1.12** `refactor(proto): auditor URL default in one place` · worker
  Files: `services/{server,model-gateway,mcp-gateway,admin,alerter}`.
  Do: `links::AUDITOR_URL`, used by all five.
  Accept: each service reads the same default. (Budget percentages stay separate, each with its own named constant.)

- [ ] **C2.1** `refactor(server): server literals into the constants file` · fast
  Files: `services/server/src/`.
  Do: move scattered literals (numbers, durations) into `constants.rs`; mechanical, no logic. Rule-2 `// fixed:` values stay.
  Accept: `cargo test` passes; the baseline for `services/server` is lower, never higher.

- [ ] **C2.2** `refactor(admin): admin literals into the constants file` · fast
  Files: `services/admin/src/`.
  Do: as C2.1, for the admin.
  Accept: the baseline for `services/admin` is lower, never higher.

- [ ] **C2.3** `refactor(model-gateway): model-gateway literals into the constants file` · fast
  Files: `services/model-gateway/src/`.
  Do: as C2.1, for `model-gateway`.
  Accept: the baseline for `services/model-gateway` is lower, never higher.

- [ ] **C2.4** `refactor(proto): mcp-gateway literals into the constants file` · fast
  Files: `services/mcp-gateway/src/`.
  Do: as C2.1, for `mcp-gateway` (the values land in the shared constants file).
  Accept: the baseline for `services/mcp-gateway` is lower, never higher.

- [ ] **C2.5** `refactor(auditor): auditor literals into the constants file` · fast
  Files: `services/auditor/src/`, `crates/tetera-audit/src/`.
  Do: as C2.1, for the auditor and `tetera-audit`.
  Accept: the baseline for the auditor is lower, never higher.

- [ ] **C2.6** `refactor(alerter): alerter literals into the constants file` · fast
  Files: `services/alerter/src/`.
  Do: as C2.1, for the alerter.
  Accept: the baseline for `services/alerter` is lower, never higher.

- [ ] **C2.7** `refactor(proto): supervisor literals into the constants file` · fast
  Files: `services/cpa-supervisor/src/`.
  Do: as C2.1, for `cpa-supervisor` (the values land in the shared constants file).
  Accept: the baseline for `services/cpa-supervisor` is lower, never higher.

- [ ] **C2.8** `refactor(proto): proxy literals and drop the baseline` · fast
  Files: `services/egress-proxy/src/`, `scripts/constants-baseline.txt`.
  Do: as C2.1, for `egress-proxy` (the values land in the shared constants file). When every count is zero, delete `scripts/constants-baseline.txt`; from then on `check-constants.sh` fails on any new literal.
  Accept: the baseline file is gone; `scripts/check-constants.sh` still fails on a fresh literal.
