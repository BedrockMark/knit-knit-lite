# 09: Freestyle

**What to build:** Creation Mode without a pattern. From the main menu the player picks a Product Template (for construction method), a cast-on count and a yarn, then knits any available stitch type in any order; no Deviations are ever flagged and there is no expected-action hint. Freestyle Projects save, resume and become Products like any other. See spec: Module 3 (Freestyle sessions); User stories 25–26.

**Blocked by:** 06

**Status:** ready-for-agent

- [x] Main menu entry to start a Freestyle Project with template, cast-on count and yarn
- [x] Session accepts any physically possible stitch type and records no Deviations
- [x] Chart panel shows the stitches made so far instead of a target chart; no next-action hint
- [x] Freestyle Projects autosave/resume and produce Products (once ticket 07 is done, this is covered by the same flow)
- [x] Tests: freestyle session never reports Deviations; impossible actions still rejected

## Comments

**2026-12-11, implementation:** Done. Screenshots: `docs/screenshots/09-main-menu.png` (the Freestyle entry in the Knit column, a Freestyle project in progress), `09-freestyle-creation.png` (a flat Freestyle dishcloth mid wrong-side row: the chart panel shows the stitches made, the next stitch's place outlined, no next-action hint).

- **Session** (`KnittingSession.freestyle(in_the_round, cast_on_count)`): no chart; `expected_action()` is only the cast-on and, once started, the bind-off; never records a Deviation. Physically impossible actions are still rejected (`can_make()`, now public). Tink and replay work as for a pattern.
- **Decision: a Freestyle project binds off only once one row/round is knitted.** Binding off straight from the cast-on is physically possible, but the Product would have no chart rows, and a Product's Pattern must be knittable (`Pattern.check()` rejects an empty chart). Like "bind off only at the start of a row", this is a game rule enforced by the session.
- **Setup** (`FreestyleSetup`: Product Template, cast-on count, yarn). The construction method comes from the template when set up and is saved with the project, so a later template change does not change how a saved project replays.
- **Worked chart** (`src/knitting/worked_chart.gd`): the stitches made, charted right side up (wrong-side stitches as their right-side cells), rows lined up on the right edge with "no stitch" padding; the row being knitted shows the stitches made so far where they will sit. Built per stitch by walking rounds, not stitches (a 15,000-stitch Freestyle scarf knits at ~2.5 ms per stitch, in budget).
- **Product:** a bound-off Freestyle project becomes a Product whose Pattern is its worked chart, named "Freestyle <template>"; knitting that Pattern with the same action log makes the same Stitch Graph with no Deviations, so Products, their save format and the Gallery need nothing Freestyle-specific.
- **Persistence:** project format 2 adds a `freestyle` setup in place of `pattern`; format 1 projects still open.
- **Menu:** "Knit freestyle" form (template, cast-on, yarn weight, colour swatch, "Start freestyle"); `YarnChoices` (colours, weights, swatch) is now shared with Design Mode.
- **Unlocks:** every stitch type is offered until ticket 11.

**2026-12-11, review:** Standards and spec review run. Fixed: `WorkedChart` moved from `src/pattern` to `src/knitting` (it reads the session and does wrong-side translation); `Freestyle` renamed `FreestyleSetup`; the construction method is saved rather than re-read from the template; template labels derived from `ProductTemplates`; a weakly typed test helper. Left as is: Project/ChartView/CreationModeScreen branch on "pattern or Freestyle" (Project is the one place most callers ask); a yo cannot be made after the last stitch of a Freestyle row (it starts the next row instead); the Freestyle note mentions binding off at a row start; menu grouping under "Sandbox" waits for ticket 11.

**2026-12-11, follow-up (user note):** The "binds off only once one row/round is knitted" rule is dropped: binding off straight from the cast-on is allowed again (it is physically possible). Such a project is **empty** (`Project.is_empty()`, for pattern projects too): finishing it shows "Empty!" and keeps nothing (the project is removed, no Product is saved); an empty bound-off project left behind says it is empty and is cleared when opened; an empty product file says "This product is empty: it was bound off straight from the cast-on."
