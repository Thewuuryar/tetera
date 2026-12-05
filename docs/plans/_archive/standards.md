---
status: done
---
# Plan: standards, docs and the foundations for extension

Next: [Order of work](priorities.md) · Index: [_index.md](../_index.md)

Status: proposed, 2026-12-01. The checks come first, each with a shrink-only baseline that records today's violations per file and fails only on new ones; stages 1-4 lower those baselines to zero, and every doc and `AGENTS.md` rule lands in the same commit as the check or code it describes. Nothing here changes behaviour: it records and enforces the standards the other tracks build on.

## Why

Reviewed at `main` `5d4ef56` there are roughly 374 `const` items and 178 literal durations outside the two constants files, no Stylelint, ESLint or `@playwright/test` in any `package.json`, and two UIs whose palettes still differ from the target in [ui-ux.md](../../style/ui-ux.md). The later tracks (routing, agents, script library) each add features that repeat the same decisions. This plan fixes the ground under them, in order: checks (stage 1), extension foundations (stage 2), the constants split (stage 3), UI tokens and components (stage 4), the docs that describe all of it (stage 5), and the CI wiring (stage 6).

## Rules that apply to everything

Condensed from the owner's standards; where a doc already says it, this plan links instead of copying.

1. **Every fact lives in one place.**
2. **Only tunables move into constants.** Protocol facts and security parameters stay beside their code with `// fixed: <why>` (anthropic-version, the hash-chain GENESIS, `NONCE_LEN`, audit key KDF params, file modes, default ports 80/443, copy buffer sizes). See [architecture.md](../../architecture.md) for the boundaries they protect.
3. **Bounds are build-time only.**
4. **Wiring stays in `compose.yaml`, `.env` and `Dockerfile` `ENV`.**
5. **No plugins that load code into a service.** A plugin is an MCP server behind `mcp-gateway`.
6. **No `Provider` trait.** An OpenAI-compatible provider is a database row; a new wire format is one enum arm. See the model-choice decision in [architecture.md](../../architecture.md#decisions).
7. **Roles pick a model; they don't grant access.**
8. **No new admin page per feature.**
9. **The judge checks actions that leave the house.** Read = fixed rules; side effect = signed approval + judge; outward in the user's name = signed approval + judge + the person's confirmation. See [architecture.md](../../architecture.md#why-each-boundary-exists).
10. **Show setup gaps; alert only on breakage.**
11. **Untrusted text never causes an action.** It is datamarked and answered in a fixed format.
12. **Code before model:** built-in handler > promoted library script > decider > worker > planner/chat.
13. **The least data to a model.** A typed input struct per role call in `tetera-proto`; schema-checked outputs.
14. **Models write the rule; code runs it.**
15. **UI code uses only tokens and components.** See [ui-ux.md](../../style/ui-ux.md).
16. **Don't add a rule nobody checks.**

## Rules for every step

- **One concern per commit**, with the exact subject below. Tests and docs go in the same commit as the code.
- **Accept check:** the step's named check passes; `cargo test` and the client and e2e suites pass; `scripts/check-isolation.sh` passes when the step touches what it covers; every stage-4 check that exists by then passes; the step's baseline is lower or unchanged, never higher.
- **Never get past a check:** no new entry in a suppressions file or baseline, and no disable comment, to make a check pass.
- **Models:** a step runs on `worker` or `fast`. A step with a migration or that touches audit or approval also carries `deep`, the model that reviews it. `worker` is @general (`lite/worker`), `fast` is `lite/fast`, `deep` is the `/review` command (`lite/deep`).
- **`AGENTS.md` lines** land with their checks: the Constants line in C0.2, and the UI token, component, look and exception lines in U1.4, each named in that step's `Do`.

## S1: standards checks

Branch `ci/standards-checks`. PR title `ci(ci): add the standards checks with shrink-only baselines`.

- [x] **C0.1** `ci(ci): add the constants check with a shrink-only baseline` · worker
  Files: new `scripts/check-constants.sh`, new `scripts/constants-baseline.txt`.
  Do: a POSIX-sh check with inline Python over non-test Rust under `services/` and `crates/`. It fails on a `const` or `static` holding a number, string or array literal outside the two constants files, and on `Duration::from_*` called with a number. A line after `// fixed: <why>` is exempt. The per-file baseline fails when a file goes above its count, and also when below without the baseline being lowered. Note `drift.rs` already has `no_script_or_template_types_in_a_number_the_constants_define`.
  Accept: `scripts/check-constants.sh` fails on a fresh literal and records today's per-file counts.

- [x] **C0.2** `ci(ci): wire the constants check into npm test and AGENTS.md` · fast · after C0.1
  Files: `package.json`, `AGENTS.md` (Commands, Conventions: Constants).
  Do: run `scripts/check-constants.sh` in `test:services:core`. Add it to the Commands list and add the Conventions Constants line: two files, `DEFAULT_*`, `MIN_*`/`MAX_*` and a LIMITS row only when the admin may change it on the Advanced page; a protocol fact or security parameter stays beside its code with `// fixed: <why>`.
  Accept: `npm run test:services:core` reaches the check; the AGENTS.md lines read true.

- [x] **C0.3** `test(admin): the LIMITS invariant test` · worker · after C0.1
  Files: `services/admin/tests/`.
  Do: one admin test on LIMITS: `min <= default <= max` per row and unique group names. Written now to guard C1's rows.
  Accept: the test passes and fails when a C1 row breaks the invariant.

- [x] **U0.1** `chore(deps): pin playwright exactly and add @playwright/test` · worker
  Files: `package.json`, `clients/desktop/package.json`.
  Do: pin `playwright` to an exact version in both files and add `@playwright/test` at the matching version (same project as playwright).
  Accept: both lockfiles resolve the pinned version; `playwright` and `@playwright/test` agree.

- [x] **U0.2** `ci(ci): admin page visual tests and the update wrapper` · worker · after U0.1
  Files: new `tests/visual/`, `scripts/`, `package.json`.
  Do: `tests/visual/` covers every admin page in `PAGE_SLUGS` at 1280 and 390 wide, light and dark, reusing `tests/e2e/page-shots.js` boot code. Mask times, counts, boot id and live chart values; fixed seed data; animation off; a few-pixels tolerance. `npm run visual` and `npm run visual:update` wrap the official Playwright Docker image pinned by digest; baselines are made and checked only inside it.
  Accept: `npm run visual` runs against the pinned image; no differences on a clean checkout.

- [x] **U0.3** `ci(ci): popup visual tests` · worker · after U0.1
  Files: new `tests/visual/`, `clients/desktop/tests/ui.test.js`.
  Do: cover the main popup states at both widths, light and dark, reusing the desktop screenshot hooks.
  Accept: the popup baselines cover every state; the test runs in the pinned image.

- Moved to [03. UI tokens and components](../03-ui-tokens.md): U0.4

- [x] **U1.1** `refactor(ui): add the line-width, focus-width and leading tokens` · fast
  Files: `clients/desktop/ui/tokens.css`, `services/admin/src/ui/tokens.css`.
  Do: decide and add `--line-w: 1px`, `--focus-w: 2px`, `--leading` to the shared token file (both copies).
  Accept: the two token copies stay byte-identical; `scripts/check-ui-tokens.sh` passes.

- [x] **U1.2** `ci(ci): add Stylelint with per-UI overrides and suppressions` · worker · after U1.1
  Files: `package.json`, `clients/desktop/package.json`, Stylelint config, new `stylelint-suppressions.json`.
  Do: pin Stylelint exactly. Core rules only: per-property-family allowed lists, `color-no-hex`, `color-named`, colour-function disallowed list, breakpoint value list, with per-UI overrides (desktop may use only base + `--d-*`). Bulk suppressions are the shrink-only baseline; `reportDisableComments` refuses disable comments.
  Accept: `npx stylelint` passes on the suppressions and fails on a new literal.

- [x] **U1.3** `ci(ci): add ESLint with noInlineConfig and suppressions` · worker
  Files: `package.json`, `clients/desktop/package.json`, ESLint config, new `eslint-suppressions.json`.
  Do: pin ESLint exactly. `no-restricted-syntax` only: string literals assigned to `*.style.*`, `+ 'px'` on a number, `style=` in a string. Bulk suppressions as the baseline; `linterOptions.noInlineConfig`.
  Accept: `npx eslint` passes on the suppressions and fails on a new literal.

- [x] **U1.4** `ci(ci): trim check-ui-tokens.sh and add the AGENTS.md UI lines` · worker · after U1.2, U1.3
  Files: `scripts/check-ui-tokens.sh`, `AGENTS.md` (Conventions: UI tokens, Admin components, Desktop components, The look, Exceptions).
  Do: trim `check-ui-tokens.sh` (its font-size/weight part moves to Stylelint) and add the layer rules: a layer file may not define a colour or redefine a base token; only base + two layer files define `--` variables. Add the AGENTS.md UI-tokens, Admin-components, Desktop-components, The-look and Exceptions lines.
  Accept: `scripts/check-ui-tokens.sh` passes and fails on a layer file that defines a colour.

## S2: extension foundations

Branch `refactor/extension-foundations`. PR title `refactor(proto): extension foundations: roles, features and manifests`.

- [x] **E1.1** `refactor(proto): finish ProviderKind where a String remains` · worker
  Files: `crates/tetera-proto/`, `services/admin/src/{admin_api,cost,cpa}.rs`, `services/server/src/snapshot.rs`, `services/model-gateway/src/lib.rs`.
  Do: one `ProviderKind` enum in `tetera-proto`, used everywhere `Kind` is a `String` today (about 87 uses; find what remains and finish it).
  Accept: no `String` kind remains outside the enum; `cargo test` passes.

- [x] **E1.2** `refactor(admin): drop the provider type CHECK with a table rebuild` · worker · deep · after E1.1
  Files: `services/admin/src/db.rs`.
  Do: a new migration drops the `CHECK (type IN ('openai','anthropic'))`, which needs a table rebuild. Append; never edit an earlier migration.
  Accept: the rebuild migration runs; `cargo test` passes; the CHECK is gone.

- [x] **E6.1** `refactor(proto): six roles with serde aliases and a purpose span` · worker
  Files: `crates/tetera-proto/src/gateway.rs`, tests.
  Do: `Role` with six variants — chat, writer, worker, planner, judge, decider. Old names parse via `#[serde(alias)]`. Each call keeps a `purpose` on its span.
  Accept: old config and request JSON parse unchanged; `cargo test` passes.

- [x] **E6.2** `refactor(admin): turn role pins into weighted lists` · worker · deep · after E6.1
  Files: `services/admin/src/{db,gateway_link}.rs`, a migration.
  Do: the same migration turns `role_pins` into weighted lists (`role, provider_id, model, weight`). When two old pins merge and point at different models, discard both and show a gap. Only chat uses Auto.
  Accept: old pins parse; a merged pin that differs shows a setup gap, not a silent skip; `cargo test` passes.

- [x] **E6.3** `refactor(admin): the roles UI and docs for six roles` · worker · after E6.2
  Files: `services/admin/src/ui/` roles templates and JS, the admin roles docs.
  Do: the roles UI edits six roles with weighted lists and shows the merge gap; update the admin docs.
  Accept: the admin browser tests pass; `scripts/check-docs.sh` passes.

- [x] **E3.1** `feat(proto): a Feature enum and per-feature settings booleans` · worker
  Files: `crates/tetera-proto/`, `/settings`.
  Do: one `Feature` enum in `tetera-proto`, one boolean per feature on `/settings`. `quick_search_enabled` and `research_enabled` become its first rows and keep their JSON names.
  Accept: the two toggles keep their JSON names and behaviour; `cargo test` passes.

- [x] **E3.2** `feat(admin): feature rows in the constants file` · worker · after E3.1
  Files: `services/admin/src/constants.rs`.
  Do: one row per feature naming its limits group, tools and handlers, roles, and whether it is private. Features are global; per-user access is a tool permission.
  Accept: `cargo test` passes; the constants baseline is unchanged.

- [x] **E4.1** `feat(proto): the manifest TOML format and parser` · worker
  Files: `crates/tetera-proto/`.
  Do: one TOML format — name, kind, effect, permission, inputs (JSON schema), `[[egress]]`, `[[credential]]` (scope `global|user|project`), tests, hash — and its parser.
  Accept: the parser round-trips a manifest; `cargo test` passes.

- Moved to [01. Search providers and extension manifests](../01-extension-manifests.md): E4.2, E4.3, E2.1, E2.2

## S3: constants

Branch `refactor/constants`. PR title `refactor(proto): two constants files and no literals outside them`.

- Moved to [02. Constants in one place](../02-constants.md): C1.0, C1.1, C1.2, C1.3, C1.4, C1.5, C1.6, C1.7, C1.8, C1.9, C1.10, C1.11, C1.12, C2.1, C2.2, C2.3, C2.4, C2.5, C2.6, C2.7, C2.8

## S4: UI tokens and components

Branch `refactor/ui-tokens`. PR title `refactor(ui): tokens and components for both UIs`. UI steps run `cargo test -p tetera-admin` and `npm test`; visual baselines must not change.

- Moved to [03. UI tokens and components](../03-ui-tokens.md): U2.1, U2.2, U2.3, U4.1, U4.2, U4.3, U4.4, U4.5, U3.1, U3.2, U3.3, U3.4

## S5: extension points and constants docs

Branch `docs/architecture-extension-points`. PR title `docs(docs): extension points, constants and UI rules`.

- Moved to [04. Standards docs and workflows](../04-standards-docs.md): E5, C5, U5, P5

## S6: standards workflows

Branch `ci/standards-workflows`. PR title `ci(ci): standards workflows and the required checks`. The owner's: agents don't edit `.github/`.

- Moved to [04. Standards docs and workflows](../04-standards-docs.md): CI

## Later and open decisions

- Moved to [Standards: later work and open decisions](../_proposals/standards-later.md)
