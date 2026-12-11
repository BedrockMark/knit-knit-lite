# 05: Pattern model

**What to build:** The Pattern as a value and everything derived from it: Product Templates (dishcloth and scarf flat, beanie in the round) each supplying a construction method and starting chart; the chart (right-side-up rows of stitch-type or "no stitch" cells); per-row stitch counts and validation (first invalid row and why); generated Written Instructions; stripes (yarn per row); stitch marker positions; real-world finished size from gauge. A Knitting Session can be created from a Pattern. See spec: Module 2; Key interactions; User stories 27–37.

**Blocked by:** 03

**Status:** ready-for-agent

- [x] Product Templates for dishcloth, scarf and beanie, each producing a valid Pattern
- [x] Per-row stitch counts; validation rejects a pattern whose row consumes a different number of loops than the previous row produced, naming the row
- [x] Written Instructions generated from the chart, using standard abbreviations and run-length phrasing (e.g. "k2, p2 to end", repeated rows grouped)
- [x] Stripes as per-row yarn; colour changes only at row/round boundaries
- [x] Stitch markers at round start and crown decrease sections for the beanie template
- [x] Real-world finished width/height (cm) derived from stitch counts and gauge
- [x] Knitting Session can be created from a Pattern and its expected actions follow the chart
- [x] Tests for each of the above through the Pattern's public interface

## Comments

**2026-12-10, implementation:** Done. Code in `src/pattern/` (`Pattern`, `PatternCheck`, `WrittenInstructions`, `ProductTemplates`) plus `KnittingSession.from_pattern()`; tests in `tests/pattern/`.

- **Chart layout:** `Pattern.chart[0]` is row 1; each row lists cells by chart column, left to right as displayed, right side up. `Pattern.NO_STITCH` (`&""`) marks grey cells. `right_side_working_order(row)` reverses a row and drops no-stitch cells; the session reverses wrong-side rows again and translates them.
- **Validation:** `check()` returns the first row (1-based) whose consumed loops differ from what the row below (or the cast-on) leaves, with a message such as "row 3 works 4 stitches, but row 2 leaves 3"; also unknown stitches and an empty chart.
- **Written Instructions:** shortest of a plain list or prefix + `*repeat*` + suffix ("k1, *yo, k2tog; rep from * to last st, k1"); identical consecutive rows grouped ("Rows 1-40: k to end."); repeating blocks of 2-4 rows written once then "Rows 3-240: rep rows 1-2."; new stitch count after shaping rows; colour letters A, B, ... with "Change to colour B." lines.
- **Stripes:** `row_colours` (one per chart row) with one `yarn_weight` per pattern; `yarn_for_row(row)`. Graph stitches and the renderer don't carry colour yet; stitches still render in one colour (Creation/Design screens will need per-row colour).
- **Markers:** `stitch_markers` are cast-on loop indices; `stitch_markers_in_round(n)` carries them through decreases. The beanie template marks the start of the round and its 8 crown sections.
- **Finished size:** widest row and row count over the yarn weight's gauge; in the round the width is the circumference. Templates (worsted): dishcloth 30 sts × 40 garter rows (16.7 cm square), scarf 30 sts k2p2 rib × 240 rows (16.7 × 100 cm), beanie 88 sts (48.9 cm round, 8 rib + 32 plain + 20 crown rounds).
- **Review fixes:** `stitch_markers_in_round` doc corrected (loops worked before each marker; in the round only); the template knit-through test now covers the scarf too.
