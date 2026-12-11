# 04: Full v1 stitch set, Deviations and tink

**What to build:** The remaining v1 stitch types (ssk, yo, m1L, m1R) through registry, session, relaxer and placeholder meshes; Deviations recorded whenever the physical stitch differs from the pattern's expected action; and tink, undoing the most recent action repeatedly. Deviations genuinely change the fabric: a missed decrease widens the crown, an extra yarn over adds a stitch and a hole. See spec: Modules 1, 3, 5; User stories 13–17.

**Blocked by:** 03

**Status:** ready-for-agent

- [x] ssk, yo, m1L, m1R defined with loops consumed/produced, RS/WS equivalents, default shortcuts and placeholder meshes
- [x] Relaxer handles increases (stitches with no stitch below) without artefacts
- [x] Session records a Deviation (position, expected, actual) when an accepted stitch differs from the expected action; Deviations are cleared when tinked
- [x] Tink undoes the last action (stitch, cast-on loop or bind-off), including across row/round boundaries, back to an empty needle
- [x] Tests: knitting a k2tog where a knit is expected records a Deviation; tinking restores identical state to never having made it; a beanie with one missed crown decrease relaxes with a measurably wider top than the correct beanie

## Comments

**2026-12-10, implementation:** Done except one visual issue (below), so "Relaxer handles increases without artefacts" stays unchecked. Screenshots: `docs/screenshots/04-lace-and-increases.png`, `docs/screenshots/04-missed-decrease.png` (viewer keys 4 and 5).

- **Registry:** ssk (S), yo (Y), m1L (L), m1R (R), plus wrong-side twins ssp (D), m1Lp (;), m1Rp (E); yo is its own wrong-side opposite. **To verify:** m1L ↔ m1Lp / m1R ↔ m1Rp assumes the purlwise make-one of the same name leans the same way from the right side; check against a knitting reference before Lesson 7.
- **Chart cursor:** the session follows the chart by loops, not stitch count. Each cell starts at the loop its preceding cells consume up to. After a Deviation that consumes more or fewer loops, the chart realigns at the next cell boundary; loops no cell starts at (left by a missed decrease, extra loops in later rounds) are uncharted: `expected_action()` is `&""` and any stitch there is accepted without a Deviation. So one missed decrease is one Deviation, and the extra stitch it leaves is never flagged again.
- **Trailing increases:** a row whose chart ends in increases (e.g. `..., m1L`) stays open after its last loop until those cells are worked; a loop-consuming action or bind-off there skips them (recorded as a Deviation) and starts the next row.
- **Early bind-off** (before the chart is finished) is a Deviation; so is knitting on when a bind-off is expected.
- **Tink** replays the action log minus its last action, so state is identical to never having made it (Deviations included). Cost is O(actions) per tink; fine for v1 sizes, revisit if large scarves feel slow.
- **Relaxer changes:** shear springs (plain stitch ↔ neighbour's loop below) keep stitches above their own loops; increases are tied loosely to the loops below their neighbours; along-round springs are symmetric again (no more compression give: with shear springs the crown no longer buckles worse, and wider rows now really widen); frame "up" averages the directions from the loop below and to the stitch above.
- **Open (visual):** in the lace viewer, stacked edge increases (k1, m1R at the start of three widening rows) bunch at the right edge; the single-widening-row test passes, the stacked case does not look clean. Needs a relaxer pass on increases (likely: spread the loops below an increase, as lifting the bar does in real knitting).
- **Review fixes:** an extra increase (e.g. a yo where a knit is charted) no longer moves the chart past the cell it was made at, so the next stitch is still checked; a skipped charted increase is one Deviation and the chart carries on; a round left short of loops by an earlier Deviation ends when its loops run out instead of waiting for a cell it cannot work. Relaxer: one spring stiffness (the dead compression-give code removed).

**2026-12-10, stacked increases fixed:** the bunching came from full relaxation's initial layout, not the springs: an increase starts half a stitch from its neighbour, so after one widening row its column sat at half spacing, and the next widening row's increase started exactly on top of the stitch beside it and folded past it. Full relaxation now spreads each row to rest width (flat: about its centre; joined rounds: evenly around the ring) before relaxing. Incremental relaxation lays out on already-relaxed loops and was not affected. Tests cover three stacked widening rows in both modes; `docs/screenshots/04-lace-and-increases.png` updated (both edges now widen and narrow symmetrically).
