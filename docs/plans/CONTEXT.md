# Plans

This folder holds the work plans, one file per plan, in the order they run.

## Layout

- Numbered plans `NN-topic.md` sit in one flat folder, in run order.
- `_archive/`: finished plans.
- `_proposals/`: plans with no steps yet.
- `_reference/`: cited reference files with no steps ([tiered-routing.md](_reference/tiered-routing.md), its design and its risks).
- [_index.md](_index.md): the generated list of plans, with status and step counts (`scripts/plan-index.sh`).

## Running the plans

- Point the `execute` agent at the first plan in [_index.md](_index.md) that isn't done. Each plan names its next one (`Next:`).
- One branch and one PR per plan, stacked on its `Base:` branch. When the base has merged, the base is `main`.
- Tests (cargo, npm test, smoke, isolation, visual) run on GitHub CI. Locally, run only `scripts/check-docs.sh`.

## Target format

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
- **Step size:** one step is one commit touching at most about 5 files. Split a larger step into `(C2.1a)`, `(C2.1b)` and so on.
- **Done when** for code: `cargo`, `npm test` and the visual tests run on CI only. A step's Done when checks what can run here, and CI runs once at the plan's end (execute's Finish).
- **CI gate step.** Put one before every step that adds a database migration, and one right after it:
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
- **Outline plan**, for a plan not yet detailed. After `## Context` comes `## Steps`, holding only the gate steps the plan needs first, then:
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
- **Rewriting a full plan:**
  - Each old open step becomes one or more numbered steps whose title ends with `(<old ID>)`.
  - The old "after X" dependencies become file order. A dependency on another plan goes in Context.
  - Check every path, function and route with @explore against the current HEAD, and correct whatever has moved.
  - Drop the old model hints (`worker`, `fast`, `deep`, `sonnet`, `haiku`, `owner`). An `owner` step becomes a gate step. A migration, audit or approval step gets a CI gate before it and after it.
  - Keep the old plan's rules that still apply in Context, such as "never get past a check" and one concern per commit.
- Old ticked steps (`- [x] **ID**`) may stay under `## Done before the rewrite`; no other old-format steps remain.

## Status

- The frontmatter `status:` is the only status. The lifecycle is `proposed → accepted → in-progress → done`, plus `reference` for a cited file with no steps.
- A plan with no `status:` counts as `proposed`; add the frontmatter when it is accepted.
- A step is ticked `[x]` in the commit that finishes it. After every tick, run `scripts/plan-index.sh` and stage `docs/plans/_index.md` in the same commit.
- [_index.md](_index.md) is generated by `scripts/plan-index.sh`; never edit it by hand. `scripts/check-docs.sh` fails when it is stale.

## Lint

`scripts/plan-index.sh --lint FILE...` prints `<file>:<line>: <problem>` and exits 1 on problems. It checks the header lines, old-format steps, required step lines, banned phrases, and `Modify:`, `Delete:` and `Test:` paths that don't exist.

It is not run in `scripts/check-docs.sh`: a later plan's `Modify:` path can disappear when an earlier plan deletes it, which would turn unrelated PRs red. It runs as a Done when check instead.

## Finished plans

Set `status: done`. Move the plan to `_archive/` with `git mv` once no live plan depends on it, fix its links, and regenerate the index.

## Rules

- A plan never overrides [AGENTS.md](../../AGENTS.md), an [ADR](../adr/README.md) or the API contract.
- A decision a plan needs goes into an ADR.
