---
status: accepted
---
# 03. UI tokens and components
Goal: put every border width, spacing, radius, colour and text size of the admin site and the desktop popup on tokens, every admin DOM node on `ui.el` or a macro, and every component in a catalogue test, with no change to any visual baseline.
Branch: agent/ui-tokens
Base: agent/constants
Previous: [02. Constants in one place](02-constants.md) · Next: [04. Standards docs and workflows](04-standards-docs.md) · Index: [_index.md](_index.md)

## Context
- Source: the old `03-ui-tokens.md`: U0.4 (stage S1, branch `ci/standards-checks`) and U2.1 to U2.3, U4.1 to U4.5, U3.1 to U3.4 (stage S4). The old stage's branch was `refactor/ui-tokens` and its PR title `refactor(ui): tokens and components for both UIs`.
- **Tests run on CI only, at the plan's end.** `npm run visual` (Playwright in docker), `cargo test -p tetera-admin`, `npm test`, Stylelint and ESLint do not run here; each step's Done when checks what `git grep`, `python3` and `scripts/check-ui-tokens.sh` can show. `scripts/visual.sh` needs docker, which agents here do not have: that is why U0.4 is a gate.
- **The visual baselines must not change in any step.** A step moves a literal onto a token only when the token has exactly that value. Never round a value to the nearest token: a literal with no exact token stays as it is (Stylelint's suppression file keeps counting it). The old text said to pick desktop steps "by looking at image diffs"; nothing can be looked at here, so exact values are the rule.
- **What `scripts/check-ui-tokens.sh` checks** (read-only here): `services/admin/src/ui/tokens.css` is byte-identical to `clients/desktop/ui/tokens.css`; the contrast pairs in both themes; and the layer rules (`services/admin/src/ui/tokens-admin.css` and `clients/desktop/ui/tokens-desktop.css`, when they exist, define no colour and redefine no base token). It keeps no count and no baseline and prints `ui tokens ok`, so every UI step says "`scripts/check-ui-tokens.sh` exits 0" and proves the move with a `git grep`. The two layer rules were added by U1.4 and are vacuous until the layer files exist.
- **Shrink-only suppression files.** `stylelint-suppressions.json` and `eslint-suppressions.json` list today's violations per file and only shrink. A step never adds an entry. Pruning the counts that these steps clear is one CI action at the plan's end (`npx stylelint --prune-suppressions`, `npx eslint --prune-suppressions`), not a per-step edit.
- **Cross-plan dependency on plan 01, which runs first.** Plan 01 rewrites `services/admin/src/ui/templates/search.html`, removes the "Claude and ChatGPT accounts" section from the admin UI (the `cpa-*` markup of `providers.html`, the `cpa-redirect` entry of `MARKUP_EXEMPT`) and changes `services/admin/src/ui/app.js` (`SETUP_GAPS` moves server-side). So every count below is a count on HEAD today and is **re-counted at the step**: for example HEAD has 8 `document.createElement` calls in `app.js` and 1 in `audit.js` (the old text said 9 in `app.js`), and 91 lines with a 1px or 2px border, outline or inset in `style.css`. Plan 02 does not touch the UI.
- **Real paths** (the old text named some loosely): the drift test is `services/admin/tests/drift.rs`; the ESLint config is `eslint.config.mjs` (flat config; suppressions in `eslint-suppressions.json`); the Stylelint config is `stylelint.config.mjs`; the baselines live in `tests/visual/snapshots/` (`snapshotDir` of `tests/visual/playwright.config.js`); the desktop UI is `clients/desktop/ui/` (`index.html`, `main.js`, `markdown.js`, `style.css`, `tokens.css`); the desktop tests are in `clients/desktop/tests/`; the style docs are `docs/style/ui-ux.md` and the new `docs/style/desktop-components.md`. A macro-to-docs test already exists in `services/admin/src/reference.rs` (`the_components_page_names_every_macro_and_shows_all_but_the_frame_ones`): U4.5 adds the script-helper half and does not repeat it.
- **Two corrections to the old steps.** (1) U3.2 runs before U3.1: the popup's `style.css` reads `--text-m` and `--text-xs` from the shared base, so moving the text scale into the admin layer first would break it. (2) The desktop `live.html` goes to `clients/desktop/tests/live.html`, not `clients/desktop/ui/`: `frontendDist` in `clients/desktop/src-tauri/tauri.conf.json` is `../ui`, so a file there would ship in the app.
- **Rules kept from `_archive/standards.md`:**
  - Every fact lives in one place; UI code uses only tokens and components ([ui-ux.md](../style/ui-ux.md)).
  - One concern per commit, with the exact subject below; tests and docs go in the same commit as the code.
  - Never get past a check: no new suppression entry and no disable comment (`noInlineConfig` is on) to make Stylelint or ESLint pass.
  - Don't add a rule nobody checks: each new rule (ESLint selector, `COVERED` row, layer rule) comes with the grep or test that shows it fires.
  - The admin site writes text with `textContent` and keeps its CSP; in the popup only `renderMarkdown` output may reach `innerHTML` (AGENTS.md).
- **Conventions:** commit scopes are `ui` and `docs` (see `CONTRIBUTING.md`). An example of a token that reads well: `--space-2` in `services/admin/src/ui/style.css`. An example of a script builder: `ui.status` in `services/admin/src/ui/components.js`.

## Steps

- [ ] 1. Gate: owner commits the first visual baselines (U0.4)
  Files: none
  Change: the owner runs `npm run visual:update` (it runs `scripts/visual.sh --update` in the pinned Playwright docker image) and commits the PNGs it writes under `tests/visual/snapshots/`. Check only for the agent; ask the owner if the check fails. From here on, no step changes a PNG.
  Commit: none (the tick goes in the next step's commit)
  Done when: `[ "$(git ls-files 'tests/visual/snapshots/**' | grep -c '\.png$')" -gt 0 ]` exits 0 (HEAD tracks 0 PNGs there; the check expects at least one baseline from the admin pages and the popup specs).
  Risk: none.
  Escalate if: the check fails: stop and ASK USER (docker and the pinned image are the owner's).

- [ ] 2. Admin border and focus widths onto tokens (U2.1)
  Files:
    - Modify: `services/admin/src/ui/style.css` (declarations of `border`, `border-top`, `border-right`, `border-bottom`, `border-left`, `border-width`, `outline`, `outline-width`, and `inset 1px` and `inset 2px` in `box-shadow`)
  Change: `1px` becomes `var(--line-w)` and `2px` becomes `var(--focus-w)` in those declarations (both tokens are already in `tokens.css`: 1px and 2px). Examples: `border: 1px solid var(--line)` becomes `border: var(--line-w) solid var(--line)`; `outline: 2px solid var(--accent)` becomes `outline: var(--focus-w) solid var(--accent)`. `outline-offset` stays. Mechanical, no visual change. Re-count first with the pattern of Done when and `git grep -cE`: it prints 91 on HEAD.
  Commit: `refactor(ui): admin border and focus widths onto tokens`
  Done when: `! git grep -nE '(^|[ ;{])(border|border-(top|right|bottom|left)|border-width|outline|outline-width): [^;]*\b[12]px|inset [12]px' -- services/admin/src/ui/style.css && scripts/check-ui-tokens.sh` exits 0 (no border literal is left; the check keeps no count).
  Risk: a `1px` that is not a border (an offset or a size) must stay; the pattern above only reads the listed properties.
  Escalate if: a width that is neither 1px nor 2px sits in a border declaration: leave it and ASK USER.

- [ ] 3. Admin spacing, breakpoints and radii onto tokens (U2.2)
  Files:
    - Modify: `services/admin/src/ui/style.css`
  Change: in `padding`, `margin`, `gap`, `row-gap`, `column-gap`, `inset`, `top`, `right`, `bottom` and `left` declarations, an exact match becomes its token: 4, 8, 12, 16, 24, 32, 40, 48 px become `var(--space-1)` to `var(--space-8)`; `border-radius: 8px` becomes `var(--radius-control)` and `16px` becomes `var(--radius-card)`. Other values (14px, 10px, 6px, 22px and the rest) stay. Breakpoints cannot be variables in CSS; the one query outside the Stylelint allow-list, `@media (min-width: 561px)`, becomes `@media not all and (max-width: 560px)`, which matches the same widths. HEAD has 16 spacing lines, 3 radius lines and 1 such query.
  Commit: `refactor(ui): admin spacing, breakpoints and radii onto tokens`
  Done when: `! git grep -nE '(^|[ ;{])(padding|margin|gap|row-gap|column-gap|inset|top|right|bottom|left)(-(top|right|bottom|left))?: [^;]*\b(4|8|12|16|24|32|40|48)px\b|border-radius: [^;]*\b(8|16)px\b|min-width: 561px' -- services/admin/src/ui/style.css && scripts/check-ui-tokens.sh` exits 0.
  Risk: the `561px` rewrite differs only for a viewport between 560 and 561 px wide (fractional widths); the visual specs use 1280 and 390.
  Escalate if: a token's value is not equal to the literal it replaces (tokens may have changed since this plan was written): leave the literal and ASK USER.

- [ ] 4. Admin colours and text onto tokens (U2.3)
  Files:
    - Modify: `services/admin/src/ui/style.css`
    - Modify: `clients/desktop/ui/tokens.css`
    - Modify: `services/admin/src/ui/tokens.css` (byte-identical copy; copy the new file over it)
  Change: HEAD has 3 `rgba(...)` in `style.css` and no hex: the two `::backdrop { background: rgba(0,0,0,.4) }` and the running-bar stripe `rgba(255,255,255,.35)`. Add to the `:root` layout block of the shared `tokens.css` (same value in both themes, so no dark override): `--scrim: rgba(0, 0, 0, 0.4);` and `--stripe: rgba(255, 255, 255, 0.35);`, and `--leading-tight: 1.3;` next to `--leading`. In `style.css`: backdrops read `var(--scrim)`, the stripe `var(--stripe)`, `line-height: 1.3` becomes `var(--leading-tight)` and `line-height: 1.5` becomes `var(--leading)`. No literal `font-size` is left on HEAD; if plan 01 adds one, it moves onto `--text-xs/s/m/l`. Colours stay in the base file, so the layer rule of `check-ui-tokens.sh` holds.
  Commit: `refactor(ui): admin colours and text onto tokens`
  Done when: `! git grep -nE 'rgba?\(|hsla?\(|#[0-9a-fA-F]{3,8}\b|line-height: [0-9.]+;|font-size: [^;]*[0-9](px|rem|em)' -- services/admin/src/ui/style.css && cmp -s clients/desktop/ui/tokens.css services/admin/src/ui/tokens.css && scripts/check-ui-tokens.sh` exits 0.
  Risk: `--leading-tight` and the two colours are new names in the shared file; the desktop ignores them.
  Escalate if: Stylelint on CI reports a new violation, or a colour needs a different value per theme: ASK USER.

- [ ] 5. Admin createElement calls onto ui.el, with the drift and ESLint rules (U4.1)
  Files:
    - Modify: `services/admin/src/ui/app.js` (the `document.createElement` calls: details, summary, dl, dt, dd, button, li, option)
    - Modify: `services/admin/src/ui/audit.js` (the local `el(tag, cls, text)` helper and its callers)
    - Modify: `services/admin/tests/drift.rs` (`COVERED`, `MARKUP_EXEMPT`)
    - Modify: `eslint.config.mjs`
  Change: (a) every `document.createElement(x)` in `app.js` becomes `ui.el(x, { ... })` (`ui.el(tag, attrs, ...children)`: `text` sets `textContent`, `on<event>` a listener, `hidden` a boolean). `audit.js` drops its `el` helper and calls `ui.el('div', { class: cls, text })` instead; the signatures differ, so every caller changes. (b) In `drift.rs` add five `Covered` rows with markers `<button`, `<input`, `<select`, `<textarea`, `<table` and `unless: " id="`: a control a script wires has an id and no macro sets one, so only an id-less hand-written control is a violation (the same device as the `status()` row). The id-less ones on HEAD are found with `git grep -nP '<(button|input|select|textarea|table)\b(?![^>]*\sid=)' -- services/admin/src/ui/templates` (8: `backup.html` 2, `live.html` 2, `people.html` 1, `security.html` 3); each becomes a `MARKUP_EXEMPT` row with a reason (a submit button of kind secondary or danger that `button()` cannot render; the demo markup in `live.html`; the panel-close button) unless a macro renders it identically. (c) ESLint is a flat config in which a later object replaces the whole option array of the same rule, so write the shared selectors once as a constant and give the admin object `[...base, ...markup]`, where `markup` holds three selectors: a call to `document.createElement`, an assignment to `.innerHTML`, a call to `insertAdjacentHTML`; the object for `services/admin/src/ui/components.js` gets `base` only, and so does the desktop object (its `main.js` still has 30 calls and one `innerHTML`; U3.3a handles them).
  Commit: `refactor(ui): admin createElement calls onto ui.el`
  Done when: `! git grep -nE 'createElement|insertAdjacentHTML' -- services/admin/src/ui ':!services/admin/src/ui/components.js' && git grep -q 'insertAdjacentHTML' -- eslint.config.mjs && git grep -q '"<table"' -- services/admin/tests/drift.rs && scripts/check-ui-tokens.sh` exits 0.
  Risk: new violations would raise counts in `eslint-suppressions.json`, which is not allowed; all calls are removed in this step. A `COVERED` row without an exemption fails `cargo test -p tetera-admin` on CI.
  Escalate if: a `createElement` has no `ui.el` equivalent (a namespace such as SVG): leave it in `components.js` as a new `ui.el` option and ASK USER.

- [ ] 6. Notifications template onto macros (U4.2)
  Files:
    - Modify: `services/admin/src/ui/templates/notifications.html`
    - Modify: `services/admin/tests/drift.rs` (`MARKUP_EXEMPT`)
  Change: inventory the raw `<button`, `<input`, `<select`, `<textarea`, `<table` in the file (20 on HEAD, all with an id: the `field` slots, the `a-remove`, `m-remove` and `a-test` buttons, the check boxes). A control moves onto a macro (`button`, `icon_button`, `field`, `number_field`, `table_head`) only when it renders byte for byte the same; one that cannot (it needs an id, and no macro sets one) stays and needs no entry after U4.1 (an id exempts it). An id-less control left is a `MARKUP_EXEMPT` row with a reason. If nothing can move, make no commit: record "no change" in the next step's commit message.
  Commit: `refactor(ui): notifications template onto macros`
  Done when: `! git grep -qP '<(button|input|select|textarea|table)\b(?![^>]*\sid=)' -- services/admin/src/ui/templates/notifications.html && scripts/check-ui-tokens.sh` exits 0 (no id-less raw control; true on HEAD and must stay true).
  Risk: the rendered page must not change; the e2e and visual runs on CI show it.
  Escalate if: a macro would change a class, attribute order or whitespace that a test or baseline sees: leave the control and ASK USER.

- [ ] 7. Providers template onto macros (U4.3)
  Files:
    - Modify: `services/admin/src/ui/templates/providers.html`
    - Modify: `services/admin/tests/drift.rs` (`MARKUP_EXEMPT`)
  Change: as step 6, for `providers.html` (18 raw controls on HEAD). Re-read the file first: plan 01 removes the `cpa-*` buttons, the `cpa-redirect` input and the `cpa-redirect` row of `MARKUP_EXEMPT`; a stale exemption fails the drift test, so this step removes any row whose marker no longer matches.
  Commit: `refactor(ui): providers template onto macros`
  Done when: `! git grep -qP '<(button|input|select|textarea|table)\b(?![^>]*\sid=)' -- services/admin/src/ui/templates/providers.html && ! git grep -q 'cpa-redirect' -- services/admin/tests/drift.rs services/admin/src/ui/templates/providers.html && scripts/check-ui-tokens.sh` exits 0.
  Risk: as step 6.
  Escalate if: `cpa-redirect` is still in the template (plan 01 is unfinished): stop and ASK USER.

- [ ] 8. Base template onto macros (U4.4)
  Files:
    - Modify: `services/admin/src/ui/templates/base.html`
    - Modify: `services/admin/tests/drift.rs` (`MARKUP_EXEMPT`)
  Change: as step 6, for `base.html` (16 raw controls on HEAD: the setup buttons, the sign-in fields, the menu, sign-out, seal and bell buttons, the search box and the unseal pair). Plan 01 may edit the setup block; re-inventory first.
  Commit: `refactor(ui): base template onto macros`
  Done when: `! git grep -qP '<(button|input|select|textarea|table)\b(?![^>]*\sid=)' -- services/admin/src/ui/templates/base.html && scripts/check-ui-tokens.sh` exits 0.
  Risk: `base.html` is the frame of every page; a changed byte moves every baseline.
  Escalate if: as step 6.

- [ ] 9. The component catalogue test and the components.md fix (U4.5)
  Files:
    - Create: `services/admin/tests/components_catalogue.rs`
    - Modify: `docs/reference/admin-ui/components.md` (the "Script helpers" section)
  Change: the macro half exists in `services/admin/src/reference.rs`. The new test `the_script_helpers_match_components_md` reads `services/admin/src/ui/components.js` and `docs/reference/admin-ui/components.md` through `CARGO_MANIFEST_DIR`, and asserts: every `ui.<name> =` export of `components.js` is named in the "Script helpers" bullets (lines starting with `- **`), every backticked name in those bullets is an export, and every `#### ` heading in the macro half names a macro of `templates/components.html`. In `components.md`, remove `button` from Controls (there is no `ui.button`) and add the exports that HEAD lacks: `help`, `helpFromAddress`, `pair`, `pairProblems`, `inlineError`, `explain`, `providerLabel`, `number`, `duration`, `DAY` (re-list them with the loop in Done when). Add any new macro or builder an earlier step added.
  Commit: `test(ui): the component catalogue test and components.md fix`
  Done when: `git grep -q 'fn the_script_helpers_match_components_md' -- services/admin/tests/components_catalogue.rs && [ "$(sed -n '/^## Script helpers/,$p' docs/reference/admin-ui/components.md | grep -cw button)" = 0 ] && scripts/check-docs.sh` exits 0, and `for n in $(grep -oE '^  ui\.[A-Za-z]+ =' services/admin/src/ui/components.js | sed -E 's/^  ui\.([A-Za-z]+) =/\1/'); do sed -n '/^## Script helpers/,$p' docs/reference/admin-ui/components.md | grep -qw "$n" || echo "missing $n"; done` prints nothing.
  Risk: `scripts/check-reference.sh` parses the page's front matter and live markers; keep both unchanged.
  Escalate if: an export is private by intent (an internal helper): ASK USER whether to document it or hide it in `components.js`.

- [ ] 10. Desktop scale tokens and popup CSS, part 1: spacing, radii and text (U3.2a)
  Files:
    - Create: `clients/desktop/ui/tokens-desktop.css`
    - Modify: `clients/desktop/ui/index.html` (a `<link>` after `tokens.css`)
    - Modify: `clients/desktop/ui/style.css`
  Change: `tokens-desktop.css` is the popup's layer: it defines only `--d-` variables, no colour, no base name (the layer rule of `check-ui-tokens.sh`). `:root { --d-space-1: 2px; --d-space-2: 4px; --d-space-3: 6px; --d-space-4: 8px; --d-space-5: 10px; --d-space-6: 12px; --d-space-7: 14px; --d-space-8: 20px; --d-radius-s: 6px; --d-radius-m: 8px; --d-radius-l: 10px; --d-radius-card: 16px; }` and the text sizes the popup writes today, each with its exact value: `--d-text-xs: 0.75rem; --d-text-m: 0.9375rem` (the two the popup reads from the base now), `--d-text-1: 12px; --d-text-2: 12.5px; --d-text-3: 13px; --d-text-4: 13.5px; --d-text-5: 14px`, and the relative sizes `--d-heading-1: 1.25em; --d-heading-2: 1.15em; --d-heading-3: 1.02em; --d-text-em-s: 0.85em; --d-text-em-m: 0.95em`. In `style.css`, only an exact match moves: `padding`, `margin`, `gap`, `inset`, `top`, `right`, `bottom`, `left` values of 2, 4, 6, 8, 10, 12, 14, 20 px; `border-radius` of 6, 8, 10, 16 px; every `font-size`, and `font: var(--text-m)/1.55 var(--sans)` becomes `var(--d-text-m)/1.55`. Values with no token (1, 3, 5, 7, 9, 16, 18, 22 px spacing; 1, 2, 3, 5, 7, 9 px radii; the `21px` in the `#input` font shorthand) stay and stay in `stylelint-suppressions.json`. Nothing is chosen by eye: the same pixel value, so the popup's baselines cannot move.
  Commit: `refactor(ui): desktop tokens and popup CSS (spacing, radii, text)`
  Done when: `test -f clients/desktop/ui/tokens-desktop.css && git grep -q 'tokens-desktop.css' -- clients/desktop/ui/index.html && ! git grep -nE '(^|[ ;{])(padding|margin|gap|inset|top|right|bottom|left)(-(top|right|bottom|left))?: [^;]*\b(2|4|6|8|10|12|14|20)px\b|border-radius: [^;]*\b(6|8|10|16)px\b|font-size: [^;]*[0-9](px|rem|em)|var\(--text-' -- clients/desktop/ui/style.css && scripts/check-ui-tokens.sh` exits 0.
  Risk: a token's value must equal the literal it replaces, byte for byte; a typo moves a baseline that this plan forbids moving.
  Escalate if: a literal appears in two properties with different needs (a gap of 6px and a radius of 6px are separate tokens): keep both names and ASK USER if unsure.

- [ ] 11. Desktop layout tokens and popup CSS, part 2: card, pad and input height (U3.2b)
  Files:
    - Modify: `clients/desktop/ui/tokens-desktop.css`
    - Modify: `clients/desktop/ui/style.css` (the `:root` block with `--pad`, `--card-w`, `--hist-w`, `--card-max-h`, and the `max-height: 180px` of `#input`)
    - Modify: `clients/desktop/ui/main.js` (`PAD`, `applyUi`, `autosize`)
    - Modify: `clients/desktop/tests/ui.test.js` (the three `getPropertyValue('--card-w')` reads)
  Change: move the four variables of `style.css`' `:root` into the layer under new names: `--d-pad: 32px; --d-card-w: 720px; --d-hist-w: 260px; --d-card-max-h: 640px;` and add `--d-input-max-h: 180px;` (the number `autosize()` in `main.js` repeats). `style.css` reads the new names, and `#input { max-height: var(--d-input-max-h) }`. In `main.js`: `applyUi` sets `--d-card-w`, `--d-hist-w`, `--d-card-max-h`; `autosize()` reads the limit from `parseFloat(getComputedStyle(el.input).maxHeight)` instead of `180`; `PAD` is read from `parseFloat(getComputedStyle(document.body).paddingLeft)` instead of `32`, so the "keep in sync" comment goes. `ui.test.js` reads `--d-card-w`. The values are unchanged.
  Commit: `refactor(ui): desktop layout tokens and popup CSS (card, pad, input)`
  Done when: `! git grep -nE -e '--(pad|card-w|hist-w|card-max-h)\b' -- clients/desktop/ui clients/desktop/tests && ! git grep -nE ', 180\)|PAD = 32' -- clients/desktop/ui/main.js && git grep -q -e '--d-input-max-h' -- clients/desktop/ui/style.css clients/desktop/ui/tokens-desktop.css && scripts/check-ui-tokens.sh` exits 0.
  Risk: `getComputedStyle(...).maxHeight` is `none` if the CSS rule is lost; `parseFloat('none')` is `NaN` and `Math.min` then returns `NaN`. The popup test types a long text on CI.
  Escalate if: the card width or window size differs in `npm --prefix clients/desktop test`: ASK USER.

- [ ] 12. Split the shared and admin token files (U3.1)
  Files:
    - Create: `services/admin/src/ui/tokens-admin.css`
    - Modify: `clients/desktop/ui/tokens.css`
    - Modify: `services/admin/src/ui/tokens.css` (byte-identical copy of the desktop file)
    - Modify: `services/admin/src/ui/templates/base.html` (a `<link>` between `tokens.css` and `style.css`)
    - Modify: `services/admin/src/lib.rs` (a `tokens-admin.css` route next to the `tokens.css` one)
  Change: `tokens.css` stays the shared base: colours in both themes, `--sans`, `--mono`, `--weight-*`, `--leading` and the `--leading-tight` of step 4, motion (`--motion`, `--motion-panel`, `--ease-panel`), `--line-w`, `--focus-w`, `--scrim`, `--stripe`, `--shadow`. Everything else moves, names unchanged, into `tokens-admin.css` under one `:root { }`: `--space-1` to `--space-8`, `--text-xs`/`s`/`m`/`l`, `--radius-control`, `--radius-card`, and the layout block (`--rail-w`, `--rail-w-collapsed`, `--panel-w`, `--btn-h*`, `--status-h`, `--chart-h`, `--box-w` and the rest of that block). Copy the new `tokens.css` over the admin copy. `lib.rs` serves the new file with `include_str!("ui/tokens-admin.css")` and the CSS content type, like `tokens.css`. The popup no longer reads any of the moved names after step 10. `scripts/check-ui-tokens.sh` already has the layer rules (U1.4); it needs no edit.
  Commit: `refactor(ui): split the shared and admin token files`
  Done when: `test -f services/admin/src/ui/tokens-admin.css && ! git grep -nE -e '^\s*--(space-[0-9]|text-(xs|s|m|l)|radius-|rail-w|panel-w|btn-h|status-h|chart-h|box-w|phone-bar-h|menu-w|search|tip-w|target-min|skeleton-h|content-w|page-w|facts-w|ref-|icon:)' -- clients/desktop/ui/tokens.css services/admin/src/ui/tokens.css && git grep -q 'tokens-admin.css' -- services/admin/src/lib.rs services/admin/src/ui/templates/base.html && cmp -s clients/desktop/ui/tokens.css services/admin/src/ui/tokens.css && scripts/check-ui-tokens.sh` exits 0.
  Risk: a popup rule that still reads a moved name would lose its value silently; `! git grep -nE 'var\(--(space|text|radius)-' -- clients/desktop/ui` must print nothing before the commit.
  Escalate if: a moved name is used by the popup, by `markdown.js` or by a test: keep it in the base and ASK USER.

- [ ] 13. Desktop components.js and the createElement calls of main.js (U3.3a)
  Files:
    - Create: `clients/desktop/ui/components.js`
    - Modify: `clients/desktop/ui/index.html` (a `<script src="components.js">` before `main.js`)
    - Modify: `clients/desktop/ui/main.js`
    - Modify: `eslint.config.mjs`
  Change: `components.js` is an IIFE that sets `window.ui` (the popup keeps its own copy; no code is shared with the admin). It exposes `el(tag, attrs, ...children)` (the same contract as the admin's: `text`, `on<event>`, `hidden`, other attributes), `iconButton(opts)`, `turn(...)`, `historyRow(...)` and `notice(...)`. They come from the repeated builds in `main.js`: `turn` from `addMessage`/`setProvider` (the node, meta, time, copy button and body), `historyRow` from the row of `renderHistory` (open, copy, delete), `notice` from `showNotice` and `addError`, `iconButton` from the copy, open and delete buttons. Re-count first: `git grep -c createElement -- clients/desktop/ui/main.js` prints 30 on HEAD. Every one becomes `ui.el(...)` or a call to the builder; one-offs (the link confirm, pairing, sources list) stay in `main.js`, built with `ui.el`. The one `innerHTML` in `setReply` stays (`renderMarkdown` output, AGENTS.md). In `eslint.config.mjs` the desktop object gets the `createElement` selector and `clients/desktop/ui/components.js` gets the base selectors only, as in step 5.
  Commit: `refactor(ui): desktop components.js`
  Done when: `! git grep -n 'createElement' -- clients/desktop/ui ':!clients/desktop/ui/components.js' && git grep -q 'window.ui = ' -- clients/desktop/ui/components.js && git grep -q 'components.js' -- clients/desktop/ui/index.html && scripts/check-ui-tokens.sh` exits 0.
  Risk: the popup's CSP (`require-trusted-types-for 'script'`, `trusted-types tetera-markdown`) allows `createElement` but no HTML strings; `components.js` must not write `innerHTML`. `clients/desktop/tests/csp.test.js` runs on CI.
  Escalate if: a builder would change the DOM (an attribute order, a class) that `clients/desktop/tests/ui.test.js` or a baseline reads: keep the old build for that node and ASK USER.

- [ ] 14. Desktop live.html (U3.3b)
  Files:
    - Create: `clients/desktop/tests/live.html`
  Change: a page for the eye, not shipped: it sits in `clients/desktop/tests/` because `frontendDist` is `../ui` (a file in `ui/` would ship). It loads `../ui/tokens.css`, `../ui/tokens-desktop.css`, `../ui/style.css` and `../ui/components.js`, sets `document.documentElement.dataset.theme` from `?theme=light` or `?theme=dark` (default `light`; two links at the top switch between the themes), and shows each of `el`, `iconButton`, `turn`, `historyRow` and `notice` in a block `data-example="<name>"`, built by calling `window.ui`.
  Commit: `docs(ui): desktop live.html`
  Done when: `test -f clients/desktop/tests/live.html && ! git ls-files clients/desktop/ui | grep -q live.html && for n in el iconButton turn historyRow notice; do grep -q "data-example=\"$n\"" clients/desktop/tests/live.html || echo "missing $n"; done` prints nothing and exits 0.
  Risk: none; nothing loads the page.
  Escalate if: a component of step 13 needs state that the page cannot fake: ASK USER.

- [ ] 15. UI-UX token split and desktop-components (U3.4)
  Files:
    - Modify: `docs/style/ui-ux.md` (the "One token set for both UIs" bullet, line 11, and the "Visual values" bullet, line 136)
    - Create: `docs/style/desktop-components.md`
  Change: in `ui-ux.md` record that `tokens.css` is the shared base (colours, type families, weights, leading, motion, `--line-w`, `--focus-w`, `--shadow`, `--scrim`, `--stripe`), that `tokens-admin.css` holds the admin's `--space-*`, `--text-*`, `--radius-*` and layout, and that `tokens-desktop.css` holds the popup's `--d-` scale and layout; a layer file defines no colour and redefines no base token (`scripts/check-ui-tokens.sh`). Give the desktop scale next to the admin's (`--d-space-1` to `--d-space-8`, the radii, the text sizes, `--d-pad`, `--d-card-w`, `--d-hist-w`, `--d-card-max-h`, `--d-input-max-h`). `desktop-components.md` has one `## <name>` section per export of `clients/desktop/ui/components.js` (`el`, `iconButton`, `turn`, `historyRow`, `notice`): what it builds, its arguments, where it is used. Start with the template of `docs/reference/admin-ui/components.md`.
  Commit: `docs(docs): ui-ux token split and desktop-components`
  Done when: `git grep -q 'tokens-admin.css' -- docs/style/ui-ux.md && git grep -q 'tokens-desktop.css' -- docs/style/ui-ux.md && [ "$(grep -c '^## ' docs/style/desktop-components.md)" -ge 5 ] && scripts/check-docs.sh` exits 0.
  Risk: `scripts/check-docs.sh` checks relative links and anchors in the new file.
  Escalate if: `ui-ux.md` says something about the tokens that the split contradicts (the "byte-identical copy" sentence stays true for `tokens.css` only): ASK USER.

- [ ] 16. The desktop catalogue test (U3.3c)
  Files:
    - Create: `clients/desktop/tests/catalogue.test.js`
    - Modify: `clients/desktop/package.json` (the `test` script)
  Change: a Node script with no browser: it reads `clients/desktop/ui/components.js` and finds every `ui.<name> =` export, reads `docs/style/desktop-components.md` and finds every `## <name>` heading, and fails when an export has no section, when a section names no export, or when `clients/desktop/tests/live.html` has no `data-example="<name>"` for an export. Add `&& node tests/catalogue.test.js` to the `test` script. It comes after U3.4 because it reads the doc that step creates (the old text put the test before the doc).
  Commit: `test(ui): the desktop component catalogue test`
  Done when: `node clients/desktop/tests/catalogue.test.js` exits 0 (it needs only Node and the three files), and `git grep -q 'catalogue.test.js' -- clients/desktop/package.json`.
  Risk: none beyond a heading spelled differently from its export.
  Escalate if: the catalogue test and the admin one (step 9) need the same helper: keep two copies, since the two UIs share no code, and ASK USER.

## Out of scope

- Changing any visual output or baseline. A step that would alter a pixel stops; the owner decides.
- Constants (plan 02) and the search-providers UI (plan 01).
- `.github/`: the workflows that run Stylelint, ESLint and the visual tests are plan 04's owner gate.
- New components beyond the catalogue above.
