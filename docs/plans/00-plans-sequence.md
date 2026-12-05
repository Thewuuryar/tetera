---
status: in-progress
---
# 00. Plans in run order
Goal: rewrite every open plan in `docs/plans/` into the execute format, numbered in run order in one flat folder and chained by `Next:` lines. The `execute` agent can then start at `00-plans-sequence.md` and continue to the end, stopping only at owner gates.
Branch: agent/plans-sequence
Base: main (agent/plans-icm, PR #181, has merged)
Next: [01. Search providers and extension manifests](01-extension-manifests.md) · Index: [_index.md](_index.md)

## Context

### How this plan runs
- This plan runs on the OpenChamber agents in `~/.config/opencode/agents/`. The **`execute`** agent runs it and hands each step to **@general**, which edits files and runs checks but never commits, pushes or calls `gh`. **@explore** checks facts against the code, **@logs** reads CI, and **@plan-expert** handles escalations.
- The only local check is `scripts/check-docs.sh`, which runs `scripts/plan-index.sh --check`. `cargo`, `npm test`, smoke and isolation run only on GitHub CI.
- **Regenerate the index after every tick.** Ticking a box changes `docs/plans/_index.md`. After each tick, run `scripts/plan-index.sh` and stage `docs/plans/_index.md` in the same commit, or CI goes red.
- From step 0 on, tick and commit `docs/plans/00-plans-sequence.md`, the repo copy of this file.

### Owner decisions (this chat, 2026-12-05)
- **Detail the near plans, outline the rest.** Plans 01–05 and 11 get full steps now, because their code exists on `main`. Plans 06–10 and 12–14 become outline plans: gate steps, then one step, *Detail this plan against main*, then the old steps as plain bullets. Writing exact files for code that doesn't exist yet would be guessing.
- **One flat folder, numbered in run order.** The `tiered-routing/` folder goes away. Finished plans go to `_archive/`. Plans with no steps go to `_proposals/`. Cited reference files go to `_reference/`.
- **One branch and PR per plan, stacked.** Each plan names its `Branch:` and its `Base:`, which is the previous plan's branch. When that branch has merged, the base is `main`.
- **Owner decisions are gate steps.** A gate step is a check only. If its check fails, `execute` stops and asks the owner.
- **This plan has its own branch, cut from `main`**, because `agent/plans-icm` (PR #181) has merged. Its PR targets `main`.
- **Every plan uses the plan-doc format** (`~/.config/opencode/skills/plan-doc/SKILL.md`), as extended by the Target format below.
- **Order:** the owner order in ADR 0019 (`_archive/priorities.md`) is kept: standards first, tiered routing, then the audit viewer, then the deferrable work. The chain stops at gate G1 at the end of plan 05 until the owner accepts the tiered routing ADR.
- **`standards.md` splits into 4 plans (01–04)**, so that each PR stays small.

### Facts checked (2026-12-05, `origin/main` at `1a488d2`)
- **G0 is merged:** `services/admin/src/constants.rs` exists on `main`.
- **ADR 0059 is Accepted, and part of it is built.** Built: the compose services, Docker stages, CI jobs and CVE ignores of the bundled CPA and SearXNG are removed (PRs #177 to #180), and tool toggles exist (`tool:<name>`). Not built: the Rust-side CPA removal (the `services/cpa-supervisor` crate, `services/admin/src/cpa.rs`, the `/cpa` routes, the `managed` column, `cpa.age`, `no_proxy("cpa")`), the SearXNG remains in Rust (`SEARXNG_*` constants, `TETERA_SEARXNG_ADDR`), `search_providers`, `SearchKind`, provider order and fallback, `search_max_provider_calls`, and the `mcp-tools` egress built from manifests. `SEARXNG_EGRESS_HOSTS` is still at `services/admin/src/constants.rs:84` and is used at `services/admin/src/egress_link.rs:153`. No plan file holds this work; plan 01 takes it.
- `docs/plans/tetera-icm.md` has all 10 steps ticked.
- The ADRs that link to plan files are 0010, 0014, 0019, 0051, 0052, 0054, 0055, 0056, 0057 and 0059. The links in 0057 include the anchor `#g16-checklist-for-each-further-mcp-server`.
- Outside the plans and the ADRs, only `docs/reference/audit/model-calls.md:13,17` and `AGENTS.md:3` link into `docs/plans/`.
- `scripts/visual.sh` uses `docker run`, so visual baselines can't be made here.

### File map (steps 2, 5 and 6)

| Now | New | status |
| --- | --- | --- |
| `docs/plans/00-plans-sequence.md` | (stays) | accepted |
| `docs/plans/tetera-icm.md` | `docs/plans/_archive/tetera-icm.md` | done |
| `docs/plans/standards.md` | `docs/plans/_archive/standards.md` | done after step 5 |
| `docs/plans/priorities.md` | `docs/plans/_archive/priorities.md` | done |
| `docs/plans/canaries.md` | `docs/plans/_archive/canaries.md` | done |
| `docs/plans/pii-redaction.md` | `docs/plans/_archive/pii-redaction.md` | done |
| `docs/plans/tiered-routing/phase-4-egress-proxy.md` | `docs/plans/_archive/egress-proxy.md` | done |
| `docs/plans/tiered-routing/phase-5a-mcp-gateway.md` | `docs/plans/_archive/mcp-gateway.md` | done after step 6 |
| `docs/plans/tiered-routing/phase-5b-research-judge.md` | `docs/plans/_archive/research-judge.md` | done after step 6 |
| `docs/plans/post-v1.md` | `docs/plans/_proposals/post-v1.md` | proposed |
| `docs/plans/container-hardening.md` | `docs/plans/_proposals/container-hardening.md` | proposed |
| `docs/plans/single-image.md` | `docs/plans/_proposals/single-image.md` | proposed |
| `docs/plans/release-branches.md` | `docs/plans/_proposals/release-branches.md` | proposed |
| `docs/plans/tiered-routing/plan.md` | `docs/plans/_reference/tiered-routing.md` | reference |
| `docs/plans/tiered-routing/design.md` | `docs/plans/_reference/tiered-routing-design.md` | reference |
| `docs/plans/tiered-routing/risks.md` | `docs/plans/_reference/tiered-routing-risks.md` | reference |
| `docs/plans/tiered-routing/phase-0-docs.md` | `docs/plans/05-routing-adr.md` | accepted |
| `docs/plans/tiered-routing/phase-1-records.md` | `docs/plans/06-routing-records.md` | accepted |
| `docs/plans/tiered-routing/phase-2-shadow.md` | `docs/plans/07-routing-shadow.md` | accepted |
| `docs/plans/tiered-routing/phase-3-auto.md` | `docs/plans/08-routing-auto.md` | accepted |
| `docs/plans/tiered-routing/phase-6-agents.md` | `docs/plans/09-agents.md` | accepted |
| `docs/plans/tiered-routing/phase-8-admin-ui.md` | `docs/plans/10-admin-routing-ui.md` | accepted |
| `docs/plans/audit-viewer.md` | `docs/plans/11-audit-viewer.md` | accepted |
| `docs/plans/tiered-routing/phase-9-executor.md` | `docs/plans/13-executor.md` | accepted |
| `docs/plans/tiered-routing/phase-10-script-library.md` | `docs/plans/14-script-library.md` | accepted |
| (new, step 5) | `docs/plans/01-extension-manifests.md` | accepted |
| (new, step 5) | `docs/plans/02-constants.md` | accepted |
| (new, step 5) | `docs/plans/03-ui-tokens.md` | accepted |
| (new, step 5) | `docs/plans/04-standards-docs.md` | accepted |
| (new, step 5) | `docs/plans/_proposals/standards-later.md` | proposed |
| (new, step 6) | `docs/plans/12-mcp-servers.md` | accepted |

`docs/plans/_archive/refactor.md` and `docs/plans/_archive/admin-redesign.md` stay where they are.

### Run order, titles, branches and old step IDs

| # | Title (`# NN. Title`) | Branch | Base | Form | Old IDs it takes |
| --- | --- | --- | --- | --- | --- |
| 01 | Search providers and extension manifests | agent/extension-manifests | agent/plans-sequence | full | ADR 0059 unbuilt bullets, E4.2, E4.3, E2.1, E2.2 |
| 02 | Constants in one place | agent/constants | agent/extension-manifests | full | C1.0–C1.12, C2.1–C2.8 |
| 03 | UI tokens and components | agent/ui-tokens | agent/constants | full | U0.4, U2.1–U2.3, U4.1–U4.5, U3.1–U3.4 |
| 04 | Standards docs and workflows | agent/standards-docs | agent/ui-tokens | full | E5, C5, U5, P5, CI |
| 05 | Tiered routing ADR and docs | agent/routing-adr | agent/standards-docs | full | P0.3–P0.11, P0.13–P0.15, P0.17, G1 |
| 06 | Routing records | agent/routing-records | agent/routing-adr | outline | P1.* |
| 07 | Routing shadow | agent/routing-shadow | agent/routing-records | outline | P2.*, P5.7, P5.8 |
| 08 | Routing Auto | agent/routing-auto | agent/routing-shadow | outline | P3.*, P5.14, P5.15 |
| 09 | Agents with MCP tools | agent/agents | agent/routing-auto | outline | P6.* |
| 10 | Admin routing UI | agent/admin-routing-ui | agent/agents | outline | P8.2–P8.6, P8.6b, P8.8, P8.9 |
| 11 | Audit viewer | agent/audit-viewer | agent/admin-routing-ui | full | AV0.1, AV1.1–AV1.3, AV2.4 |
| 12 | MCP server registry | agent/mcp-servers | agent/audit-viewer | outline | G16, P5A.16, P8.6g |
| 13 | Executor | agent/executor | agent/mcp-servers | outline | G10, P9.* |
| 14 | Script library | agent/script-library | agent/executor | outline | G11, P10.*, P8.7 |

`P0.16` is dropped: O0.3 already replaced it. Its line becomes a plain note in 05.

### Target format (step 4 writes this into `docs/plans/CONTEXT.md`; steps 7–14 follow it)
A plan file:
```
---
status: accepted
---
# NN. <Title>
Goal: one sentence.
Branch: agent/<topic>
Base: <previous plan's branch>
Previous: [NN. Title](NN-x.md) · Next: [NN. Title](NN-x.md) · Index: [_index.md](_index.md)

## Context
- Source: the old file and the old step IDs this plan holds.
- Decisions with reasons, gates, cross-plan dependencies, conventions with an example file.

## Steps
- [ ] 1. <Imperative title> (<old ID>)
  Files:
    - Modify: `path` (function or lines)
    - Create: `path`
    - Test: `path`
  Change: concrete names, values, behaviour.
  Commit: `type(scope): subject` (the old step's subject when there is one)
  Done when: a command runnable here (python3 scripts, `git grep` for the new test name, `scripts/check-*.sh`) and its expected result.
  Risk: …
  Escalate if: …

## Done before the rewrite
(the old ticked `- [x] **ID**` lines, word for word; only in files that had any)

## Out of scope
```
- The last plan has `Next: none`.
- **Step size:** one step is one commit touching at most about 5 files. Split larger old steps into `(C2.1a)`, `(C2.1b)` and so on.
- **Done when** for code: `cargo`, `npm test` and the visual tests run on CI only. A step's Done when checks what can run here, and CI runs once at the plan's end (execute's Finish).
- **CI gate step.** Put one before every step that adds a database migration, and one right after it (the user's CI rule):
  ```
  - [ ] N. CI gate before <next step title>
    Files: none
    Change: `git push -u origin <branch>`, then ask @logs for the CI result of HEAD.
    Commit: none (the tick goes in the next step's commit)
    Done when: @logs reports every CI job on HEAD green.
    Risk: none.
    Escalate if: a job is red. Fix it here if this branch caused it; otherwise ASK USER.
  ```
- **Gate step**, for an owner decision or owner-only work (`.github/`, accepting an ADR, keys, contracts, anything needing docker):
  ```
  - [ ] N. Gate G<k>: <what the owner does>
    Files: none
    Change: none; check only. Ask the owner if the check fails.
    Commit: none (the tick goes in the next step's commit)
    Done when: <a runnable check, e.g. `grep -q '| Accepted |' <(grep 0060 docs/adr/README.md)`>, or "the owner confirms <x> in chat" when nothing can be checked.
    Risk: none.
    Escalate if: the check fails: stop and ASK USER.
  ```
- **Outline plan** (06–10, 12–14). After `## Context` comes `## Steps`, holding only the gate steps the old plan needs first, then:
  ```
  - [ ] N. Detail this plan against main
    Files:
      - Modify: `docs/plans/NN-x.md`
    Change: turn each bullet under "## Outline" into full steps in the Target format of docs/plans/CONTEXT.md, checked against the code with @explore. Insert them after this step, numbered from N+1; add gate and CI gate steps where needed; delete "## Outline".
    Commit: `docs(docs): detail plan NN`
    Done when: `scripts/plan-index.sh --lint docs/plans/NN-x.md && scripts/plan-index.sh --check` exits 0, and every old ID from the Outline appears in a step title.
    Risk: the code has moved on since the outline was written; the steps follow the code, not the outline.
    Escalate if: a step needs a decision that no ADR, design or `_reference/` file records: ASK USER.
  ```
  Then `## Outline`: the old open steps word for word, with `- [ ] **ID**` changed to `- **ID**` (no checkbox).
- **Rewriting a full plan** (steps 7–12):
  - Each old open step becomes one or more numbered steps whose title ends with `(<old ID>)`.
  - The old "after X" dependencies become file order. A dependency on another plan goes in Context.
  - Check every path, function and route with @explore against the current HEAD. Correct whatever has moved; ADR 0059 and G0 being merged are the known changes.
  - Map the old model hints (`worker`, `fast`, `deep`, `sonnet`, `haiku`, `owner`): drop them. An `owner` step becomes a gate step. A `deep` step (migration, audit or approval) gets a CI gate before it and after it.
  - Keep the old plan's rules that still apply in Context, such as "never get past a check" and one concern per commit.

### execute.md change (step 17; the owner applies it; outside the repo)
In `~/.config/opencode/agents/execute.md`:
- At the end of **Start**, add:
  > 5. In the first step's commit, set the plan's frontmatter to `status: in-progress`. After every tick, run `scripts/plan-index.sh` and stage `docs/plans/_index.md` in the same commit.
  > 6. Create the branch from the plan's `Base:` branch (`git switch -c <Branch> origin/<Base>`). If that branch has no open PR (`gh pr list --head <Base> --state open` prints nothing), create it from `origin/main` instead.
- Under **For each step**, add:
  > 4. After a step that changes the plan file itself, re-read the plan before the next step.
  > 5. A step titled `Gate …`: run its Done when yourself. If it fails, stop and ask the user; do not call @plan-expert. A step titled `CI gate …` may push.
- Replace **Finish** with:
  > Finish, when all steps are ticked:
  > 1. In the last commit, set `status: done` and regenerate the index. Push: `git push -u origin <branch>`.
  > 2. For CI results, use @logs; don't read the logs yourself.
  > 3. When CI is green: `/home/openchamber/.local/bin/gh pr create --base <Base, or main if Base has no open PR> --fill --draft`.
  > 4. If the plan names `Next: [..](NN-x.md)`, report this plan in two lines, then start that plan at Start step 1. Stop after this plan instead if the user said so. On `Next: none`, report every plan run, with its PR links, escalations and decisions.

### Uncommitted local state
- Leave the untracked `.openchamber/` alone. Never run `git add -A`, `git add .` or `git commit -a`; stage only the files a step names.

### Conventions
- Commits use Conventional Commits, lower case, ≤ 72 characters; scopes are listed at `CONTRIBUTING.md:124`.
- Every move uses `git mv`.
- Never force-push; if history has to change, push `agent/plans-sequence-2`. Never push to `main`, never merge, never touch `.github/`.
- Link-only ADR fixes are editorial under ADR 0001 rule 17: no Amendments line, and their own commit.

### Rejected alternatives (do not drift back)
- **Detailing every plan now:** the steps for phases 2–10 would go stale as the earlier plans change the code.
- **Keeping the `tiered-routing/` folder:** the owner wants one flat folder in run order.
- **One long branch for every plan:** one huge PR.
- **Running `--lint` in `check-docs.sh`:** a later plan's `Modify:` path can disappear when an earlier plan deletes it, which would turn unrelated PRs red. The lint runs only as a Done when check.
- **Changing the ADR 0019 order** (the audit viewer earlier): not decided. That would need an ADR amendment.

### PR (Finish)
`/home/openchamber/.local/bin/gh pr create --base main --draft --title "docs(docs): plans in run order for the execute agent" --body-file /tmp/opencode/pr-plans-sequence.md`. The token cannot edit a PR after it is created, so step 16 writes the body first.

## Steps

- [x] 0. Branch from agent/plans-icm and bring this plan into the repo
  Files:
    - Create: `docs/plans/00-plans-sequence.md` (copy of `/home/openchamber/.opencode/plan/plan-plans-sequence.md`)
  Change: `git fetch origin && git switch -c agent/plans-sequence origin/agent/plans-icm`. Copy the plan file, then run `scripts/plan-index.sh`.
  Commit: `docs(docs): add the plan for plans in run order`
  Done when: `git branch --show-current` prints `agent/plans-sequence`; `grep -c '^- \[ \] [0-9]' docs/plans/tetera-icm.md` prints `0`; `scripts/check-docs.sh` exits 0.
  Risk: none.
  Escalate if: `tetera-icm.md` has an unticked step, or `docs/plans/` differs from the File map's "Now" column.

- [x] 1. Add a plan lint to plan-index.sh
  Files:
    - Modify: `scripts/plan-index.sh`
  Change: add a mode `scripts/plan-index.sh --lint FILE...`. It writes nothing, prints `<file>:<line>: <problem>` for each problem, and exits 1 if there are any. Document it in the header comment. Problems:
    - no frontmatter `status:`, or no line starting `Goal:`, `Branch:` or `Base:`, or no line matching `Next: (\[.+\]\(.+\)|none)`;
    - an open old-format step (`^- \[ \] \*\*`);
    - an open numbered step (`^- \[ \] \d+\. `) whose block (up to the next line starting `- [` or `## `) lacks any of the lines `Files:`, `Change:`, `Done when:`, `Risk:`, `Escalate if:`;
    - any of the phrases `as needed`, `TBD`, `etc.`, `handle edge cases` in an open step's block, outside backticks;
    - a backticked path on a `Modify:`, `Delete:` or `Test:` line of an open step that does not exist. Cut a trailing `:<lines>` or ` (…)` from the path, and check only tokens that contain a `/`. Don't report a path that appears on a `Create:` line of any file under `docs/plans/`.
  Lines inside fenced code blocks are skipped.
  Commit: `docs(docs): add a plan lint to plan-index.sh`
  Done when: write two throwaway fixtures. `/tmp/opencode/lint-good.md` is a plan in the Target format with one open step that modifies `scripts/plan-index.sh`. `/tmp/opencode/lint-bad.md` has one step without `Done when:` and one that modifies `nope/x.rs`. Then `scripts/plan-index.sh --lint /tmp/opencode/lint-good.md` exits 0. `scripts/plan-index.sh --lint /tmp/opencode/lint-bad.md` exits 1 and prints 2 problems. `scripts/plan-index.sh --lint docs/plans/standards.md` exits 1 and reports old-format steps. `scripts/check-docs.sh` exits 0. (This plan is linted in step 15, once the files it names exist.)
  Risk: none.
  Escalate if: none expected.

- [x] 2. Move and rename the plan files (no ADR edits)
  Files:
    - Move: every File map row that has a path in "New" and is not "(new …)", with `git mv`. `docs/plans/tiered-routing/` ends empty and disappears.
    - Modify: every tracked `*.md` outside `docs/adr/` whose links or repo paths name a moved file. That includes `docs/reference/audit/model-calls.md` and the moved files.
    - Modify: the frontmatter of `_archive/tetera-icm.md`, `_archive/priorities.md`, `_archive/egress-proxy.md`, `_archive/canaries.md` and `_archive/pii-redaction.md` to `status: done`; of the three `_reference/` files to `status: reference`; of the four `_proposals/` files to `status: proposed`; of the renamed 05–11, 13 and 14 to `status: accepted`.
  Change: copy `/tmp/opencode/relink.py` to `/tmp/opencode/relink2.py`. If it is missing, write it as `tetera-icm.md` step 1 describes: resolve each relative link against the file's old directory, map it, then make it relative to the new directory; also replace plain repo paths. Changes in the copy:
    - it reads the map from `/tmp/opencode/map2.txt` (one `old new` pair per line, built from the File map);
    - `DIRMAP = {'docs/plans/tiered-routing': 'docs/plans'}`;
    - its plain-path list also maps `docs/plans/tiered-routing/` to `docs/plans/`.
  Run it on every tracked `.md` file outside `docs/adr/`. Neither script is committed. Leave the `Previous / Next` lines alone; step 15 rewrites them.
  Commit: `docs(docs): flatten the plans into run order`
  Done when: `test ! -e docs/plans/tiered-routing`; `git grep -n 'tiered-routing/' -- ':!docs/adr' ':!docs/plans/00-plans-sequence.md' ':!docs/plans/_archive'` prints nothing; `scripts/check-docs.sh` reports broken links only in `docs/adr/` (step 3 fixes those).
  Risk: a link inside a moved file that pointed into its own old folder ends up at the wrong depth. Resolving first and then relativizing handles this, and check-docs catches anything missed.
  Escalate if: check-docs reports a broken link outside `docs/adr/`, or a file that isn't Markdown names a moved path (`git grep -n 'docs/plans/' -- ':!*.md'`).

- [x] 3. Fix plan links in the ADRs (editorial)
  Files:
    - Modify: the `docs/adr/*.md` files whose links name a moved plan (expected: 0010, 0014, 0019, 0051, 0052, 0054, 0055, 0056, 0057, 0059).
  Change: run `/tmp/opencode/relink2.py` on `docs/adr/*.md`. Only link targets change. Anchors stay as they are: `#g16-checklist-for-each-further-mcp-server` still exists in `_archive/mcp-gateway.md`. Add no Amendments line.
  Commit: `docs(adr): editorial: plan links follow the flat plans folder`. The body says this is a moved-path edit under ADR 0001 rule 17.
  Done when: `scripts/check-docs.sh` exits 0, and `git show --stat HEAD` lists only `docs/adr/` files and `docs/plans/_index.md`.
  Risk: none beyond step 2.
  Escalate if: an ADR line needs more than a path change.

- [x] 4. Rewrite the plans contract
  Files:
    - Modify: `docs/plans/CONTEXT.md`
  Change: rewrite it in under 120 lines with these sections:
    - `# Plans`.
    - `## Layout`: numbered plans `NN-topic.md` in run order, `_archive/`, `_proposals/`, `_reference/`, `_index.md`.
    - `## Running the plans`: point `execute` at the first plan in `_index.md` that isn't done. Each plan names its next one. One branch and PR per plan, stacked on `Base:`. Tests run on CI; locally, `scripts/check-docs.sh`.
    - `## Target format`: the plan skeleton, step size, Done when rules, CI gate step, gate step, outline plan, and the rules for rewriting a full plan, all copied from this plan's Context "Target format".
    - `## Status`: as now, plus regenerating the index after every tick.
    - `## Lint`: `scripts/plan-index.sh --lint FILE`, and why it is not in check-docs.
    - `## Finished plans`: as now.
    - `## Rules`: as now.
  Drop the "folder with `plan.md` plus phase files" form and the old-format step form, except for one line: old ticked steps may stay under `## Done before the rewrite`.
  Commit: `docs(docs): plans contract for numbered plans and gates`
  Done when: `scripts/check-docs.sh` exits 0, and `grep -c '^## ' docs/plans/CONTEXT.md` prints `8`.
  Risk: none.
  Escalate if: none expected.

- [x] 5. Split the open standards steps into plans 01–04
  Files:
    - Create: `docs/plans/01-extension-manifests.md`, `docs/plans/02-constants.md`, `docs/plans/03-ui-tokens.md`, `docs/plans/04-standards-docs.md`, `docs/plans/_proposals/standards-later.md`
    - Modify: `docs/plans/_archive/standards.md`
  Change:
    - Move each open `- [ ] **ID**` block (its line and its indented lines) from `_archive/standards.md` into the plan the Run order table names, word for word, under `## Steps`. Each new file gets frontmatter, its `# NN. Title`, `Branch:`, `Base:` and `Goal: TBD in step N` (steps 7–10 replace it), plus the section heading and branch line of the stage it came from.
    - Move the "Later" and "Open owner decisions" sections into `_proposals/standards-later.md` (`status: proposed`, `# Standards: later work and open decisions`).
    - In `_archive/standards.md`, replace each moved block with one plain bullet, `- Moved to [NN. Title](../NN-x.md): <IDs>`, and set `status: done`.
  Commit: `docs(docs): split the open standards steps into plans 01-04`
  Done when: `grep -c '^- \[ \] \*\*' docs/plans/_archive/standards.md` prints `0`; the Total row's Open value in `docs/plans/_index.md` equals the one before this step (43 steps moved); `scripts/check-docs.sh` exits 0.
  Risk: an indented continuation line is left behind. The open-count check catches a lost step line, not a lost detail line; diff the moved blocks.
  Escalate if: an open standards step fits none of 01–04.

- [x] 6. Move the leftover routing steps to the plans that run them
  Files:
    - Create: `docs/plans/12-mcp-servers.md` (P5A.16 from `_archive/mcp-gateway.md`, P8.6g from `10-admin-routing-ui.md`)
    - Modify: `docs/plans/07-routing-shadow.md` (gains P5.7 and P5.8), `docs/plans/08-routing-auto.md` (gains P5.14 and P5.15), `docs/plans/14-script-library.md` (gains P8.7), `docs/plans/_archive/research-judge.md`, `docs/plans/_archive/mcp-gateway.md`, `docs/plans/10-admin-routing-ui.md`
  Change: move the blocks word for word, in the same way as step 5. Leave a `- Moved to …` bullet in the source file. Set `_archive/research-judge.md` and `_archive/mcp-gateway.md` to `status: done`. `12-mcp-servers.md` gets frontmatter, its title, `Branch:` and `Base:`, and a link to the G16 checklist in `_archive/mcp-gateway.md`.
  Commit: `docs(docs): move the leftover routing steps to their plans`
  Done when: `grep -c '^- \[ \] \*\*' docs/plans/_archive/research-judge.md docs/plans/_archive/mcp-gateway.md` prints `0` for both; the Total row's Open value is unchanged; `scripts/check-docs.sh` exits 0.
  Risk: none.
  Escalate if: the four P5 leftovers turn out to depend on Phase 6 (in that case they belong in 09).

- [x] 7. Rewrite plan 01 with full steps
  Files:
    - Modify: `docs/plans/01-extension-manifests.md`
  Change: rewrite in the Target format.
    - First, list each ADR 0059 Decision bullet that is not built on HEAD. Check each with @explore: `search_providers`, `SearchKind`, ordered fallback, `search_max_provider_calls` (1..`MAX_SEARCH_PROVIDERS`=5, default `MAX_SEARCH_PROVIDERS - 4`), egress `from = "configured_urls"`, the shared `mcp-tools` source. Each unbuilt bullet becomes a step titled `(ADR 0059)`, ahead of E4.2.
    - Then E4.2, E4.3, E2.1 and E2.2. Add CI gates around each migration.
    - Base: `agent/plans-sequence`.
  Commit: `docs(docs): plan 01 in the execute format`
  Done when: `scripts/plan-index.sh --lint docs/plans/01-extension-manifests.md && scripts/plan-index.sh --check && scripts/check-docs.sh` exits 0; `for id in E4.2 E4.3 E2.1 E2.2 'ADR 0059'; do grep -q "^- \[ \] [0-9]*\. .*($id" docs/plans/01-extension-manifests.md || echo "missing $id"; done` prints nothing.
  Risk: the ADR 0059 work is the biggest unplanned piece. The rewrite must take its decisions from the ADR text, not invent them.
  Escalate if: an ADR 0059 bullet is ambiguous about a name, a route or a migration: ASK USER.

- [x] 8. Rewrite plan 02 with full steps
  Files:
    - Modify: `docs/plans/02-constants.md`
  Change: rewrite in the Target format.
    - Done when for each step: `scripts/check-constants.sh` exits 0, and `scripts/constants-baseline.txt` has fewer lines than before the step.
    - Copy the open owner decision on budget percentages from `_proposals/standards-later.md` into Context ("do not merge; each gets its own named constant").
  Commit: `docs(docs): plan 02 in the execute format`
  Done when: the lint, `--check` and check-docs pass as in step 7, and the ID loop over `C1.0 C1.1 C1.2 C1.3 C1.4 C1.5 C1.6 C1.7 C1.8 C1.9 C1.10 C1.11 C1.12 C2.1 C2.2 C2.3 C2.4 C2.5 C2.6 C2.7 C2.8` prints nothing. Use `($id)` or `($id[a-z])` in the grep, so that C1.1 does not match C1.10.
  Risk: none.
  Escalate if: a constant has moved since 2026-12-01 so that a step is already done; tick nothing, ASK USER whether to drop the step.

- [x] 9. Rewrite plan 03 with full steps
  Files:
    - Modify: `docs/plans/03-ui-tokens.md`
  Change: rewrite in the Target format.
    - U0.4 becomes the first step, `Gate: owner commits the first visual baselines`, because `scripts/visual.sh` needs docker. Done when: `git ls-files 'tests/visual/**' | grep -c '\.png$'` prints a number above 0.
    - Done when for each UI step: `scripts/check-ui-tokens.sh` exits 0. Note in Context that the visual tests run on CI.
  Commit: `docs(docs): plan 03 in the execute format`
  Done when: the lint, `--check` and check-docs pass, and the ID loop over `U0.4 U2.1 U2.2 U2.3 U4.1 U4.2 U4.3 U4.4 U4.5 U3.1 U3.2 U3.3 U3.4` prints nothing.
  Risk: none.
  Escalate if: none expected.

- [x] 10. Rewrite plan 04 with full steps
  Files:
    - Modify: `docs/plans/04-standards-docs.md`
  Change: rewrite in the Target format. The `CI` step becomes the last step, `Gate: owner adds the standards workflows`, because agents don't edit `.github/`. Its Done when: `grep -q 'third-party-notices' .github/workflows/ci.yml && grep -lq 'visual' .github/workflows/*.yml`.
  Commit: `docs(docs): plan 04 in the execute format`
  Done when: the lint, `--check` and check-docs pass, and the ID loop over `E5 C5 U5 P5 CI` prints nothing.
  Risk: none.
  Escalate if: none expected.

- [x] 11. Rewrite plan 05 with full steps
  Files:
    - Modify: `docs/plans/05-routing-adr.md`
  Change: rewrite in the Target format.
    - The ticked P0.1, P0.2 and P0.12 go under `## Done before the rewrite`.
    - P0.16 becomes a plain note.
    - P0.17 becomes a gate: the owner confirms that the claude.ai project doc is updated.
    - The last step is `Gate G1: owner accepts the tiered routing ADR`. Done when: its row in `docs/adr/README.md` reads `Accepted`.
    - The new ADR takes the next free number after 0059.
    - Each ADR amendment step checks the design (`_reference/tiered-routing-design.md`) against ADR 0059. A design sentence that ADR 0059 contradicts, such as the bundled `searxng`, is not carried into an amendment; it is listed in Context for the owner.
  Commit: `docs(docs): plan 05 in the execute format`
  Done when: the lint, `--check` and check-docs pass, and the ID loop over `P0.3 P0.4 P0.5 P0.6 P0.7 P0.8 P0.9 P0.10 P0.11 P0.13 P0.14 P0.15 P0.17 G1` prints nothing.
  Risk: the design predates ADR 0059.
  Escalate if: the design and ADR 0059 conflict on something an amendment must state: ASK USER.

- [x] 12. Rewrite plan 11 with full steps
  Files:
    - Modify: `docs/plans/11-audit-viewer.md`
  Change: rewrite in the Target format.
    - AV0.2, AV2.1, AV2.2 and AV2.3 go under `## Done before the rewrite`.
    - AV0.1 (ADR 0011 amendment) is followed by `Gate: owner accepts the ADR 0011 amendment`. Done when: the amendment line in `docs/adr/0011-*.md` no longer says "proposed".
    - Keep the Risks and "Not planned" sections, under Context and Out of scope.
  Commit: `docs(docs): plan 11 in the execute format`
  Done when: the lint, `--check` and check-docs pass, and the ID loop over `AV0.1 AV1.1 AV1.2 AV1.3 AV2.4` prints nothing.
  Risk: none.
  Escalate if: none expected.

- [x] 13. Turn plans 06–10 into outline plans
  Files:
    - Modify: `docs/plans/06-routing-records.md`, `docs/plans/07-routing-shadow.md`, `docs/plans/08-routing-auto.md`, `docs/plans/09-agents.md`, `docs/plans/10-admin-routing-ui.md`
  Change: apply the outline form from the Target format. Old ticked steps go under `## Done before the rewrite`. Gates per plan, before the Detail step:
    - 06: G1 (the routing ADR is Accepted in `docs/adr/README.md`).
    - 07: G2 (decider provider and test keys; the owner confirms in chat). G4 (zero-retention record; the owner confirms) and G5 (self-hosted decider) go just before the outline bullets they block, as a note in the Detail step's Change.
    - 08: G7 (the owner confirms the shadow results meet the bar).
    - 09: none.
    - 10: none.
  Every Context links `_reference/tiered-routing.md` for gates and assumptions and `_reference/tiered-routing-design.md` for the design.
  Commit: `docs(docs): plans 06-10 as outline plans`
  Done when: `scripts/plan-index.sh --lint` on the 5 files, `--check` and check-docs exit 0; `grep -c '^- \[ \] \*\*' docs/plans/0[6-9]-*.md docs/plans/10-*.md` prints `0` for each.
  Risk: none.
  Escalate if: none expected.

- [x] 14. Turn plans 12–14 into outline plans and update the routing reference
  Files:
    - Modify: `docs/plans/12-mcp-servers.md`, `docs/plans/13-executor.md`, `docs/plans/14-script-library.md`, `docs/plans/_reference/tiered-routing.md`
  Change:
    - Outline form for 12 (gate G16: the owner approves the first further MCP server against the checklist and confirms in chat), 13 (gate G10) and 14 (gate G11).
    - In `_reference/tiered-routing.md`, replace the Phases table with a table mapping each phase to its new file (05–10, 13, 14, and `_archive/` for 4, 5A and 5B). Delete `## How to run`; move its rule bullets under a heading `## Rules for the routing plans`. Mark G0, G8, G9 and G12–G15 as done (G0 merged; the others decided as the table says).
  Commit: `docs(docs): plans 12-14 as outline plans`
  Done when: the lint on the 3 plans, `--check` and check-docs exit 0, and `grep -n 'How to run' docs/plans/_reference/tiered-routing.md` prints nothing.
  Risk: none.
  Escalate if: none expected.

- [x] 15. Chain the plans with Previous / Next lines
  Files:
    - Modify: the Previous, Next and Index line of `docs/plans/00-plans-sequence.md` and of 01–14. Also check that each `Base:` line matches the Run order table.
  Change: plan NN's line reads `Previous: [NN-1 title](…) · Next: [NN+1 title](…) · Index: [_index.md](_index.md)`. 00 has no Previous; 14 has `Next: none`. In `_archive/`, `_proposals/` and `_reference/`, delete the Previous/Next part and keep `Index: [_index.md](../_index.md)`.
  Commit: `docs(docs): chain the plans in run order`
  Done when: `for f in docs/plans/[0-9][0-9]-*.md; do grep -o 'Next: \[[0-9][0-9]\|Next: none' "$f" | head -1; done | tr '\n' ' '` prints `Next: [01 Next: [02 … Next: [14 Next: none`, 15 entries in order; `scripts/plan-index.sh --lint docs/plans/[0-9][0-9]-*.md` and `scripts/check-docs.sh` exit 0.
  Risk: none.
  Escalate if: none expected.

- [ ] 16. Write the PR body
  Files:
    - Create: `/tmp/opencode/pr-plans-sequence.md` (outside the repo, not committed)
  Change: fill the sections of `.github/pull_request_template.md`.
    - **What and why:** plans are flat and numbered in run order, in the execute format, chained by `Next:`; 01–05 and 11 have full steps, the rest are outlines. Stacked on #181.
    - **Owner gates, in run order:** U0.4 baselines (03), the standards workflows (04), G1 (05, 06), the ADR 0011 amendment (11), G2, G4 and G5 (07), G7 (08), G16 (12), G10 (13), G11 (14). Add one line: the ADR 0059 search-provider work is now in plan 01.
    - **Verified:** `scripts/check-docs.sh` and the plan lint, run locally.
    - **Not verified:** the outline plans' steps (each is detailed when it starts).
    - **Notes for the reviewer:** AI-agent box ticked; steps 2 and 3 are only green together.
  Commit: none (the tick goes in step 17's commit).
  Done when: `test -s /tmp/opencode/pr-plans-sequence.md` and `grep -q 'Owner gates' /tmp/opencode/pr-plans-sequence.md`.
  Risk: none.
  Escalate if: none expected.

- [ ] 17. Gate: owner applies the execute.md change
  Files: none
  Change: none; check only. Ask the owner to apply the text under Context "execute.md change". Without it, `execute` stops after this plan instead of continuing to 01.
  Commit: `docs(docs): tick the last plan step` (the ticks for steps 16 and 17, with the regenerated index)
  Done when: `grep -q 'Next: none' ~/.config/opencode/agents/execute.md && grep -q 'plan-index.sh' ~/.config/opencode/agents/execute.md`.
  Risk: none.
  Escalate if: the check fails: stop and ASK USER.

## Out of scope
- **Code, build and CI:** `crates/`, `services/`, `clients/`, `tests/`, `deploy/`, `.github/`, `compose*.yaml`, `Dockerfile`, `package.json`. The only script change is `scripts/plan-index.sh`.
- **ADRs:** anything beyond the step 3 link targets. No new ADR, no amendment, no change to `docs/adr/README.md`. The ADR 0019 order is not changed.
- **Running any plan 01–14:** this plan only writes them.
- **`_proposals/` contents:** moved, not rewritten or broken down.
- **`_archive/` bodies:** only the moved-step bullets, the status lines and the link fixes.
- **`~/.config/opencode/`:** the owner applies the execute.md change (step 17); no step edits it.
- **The untracked `.openchamber/` folder.**
