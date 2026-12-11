# 03: Flat knitting

**What to build:** Flat construction end to end: cast on, rows worked back and forth with the work turning at each row end, purl, wrong-side rows where the expected key is the physical action (a chart knit cell on a wrong-side row is a purl), bind off, and yarn weight → gauge setting stitch rest size. A garter dishcloth relaxes into a flat, correctly sized square in the debug viewer. See spec: Modules 1, 3, 5, 7; Key interactions.

**Blocked by:** 02

**Status:** ready-for-agent

- [x] Purl added to the Stitch Type registry with knit ↔ purl as RS/WS opposites
- [x] Session supports flat construction: rows alternate right side / wrong side, row read in reverse on the wrong side, expected action translated to the physical action
- [x] Bind-off phase: one action per stitch; binding off the last stitch moves the session to finished
- [x] Yarn = colour + yarn weight; each yarn weight maps to a gauge (stitches and rows per 10 cm) that sets stitch rest size
- [x] Relaxer lays out flat work from a plane; garter and stockinette swatches render in the debug viewer
- [x] Tests: wrong-side expected actions, bind off to finished, swatch width/height match gauge within tolerance, bulkier yarn makes a larger swatch

## Comments

**2026-12-10, implementation:** Done. Screenshots: `docs/screenshots/03-stockinette.png`, `docs/screenshots/03-garter.png` (viewer keys 1/2/3 switch beanie/stockinette/garter; `--fabric=` for screenshots).

- **Registry:** purl (P) and p2tog (G, beside T) added; p2tog is the wrong-side twin of k2tog (user allowed extra stitch types). A test checks every wrong-side opposite is defined and maps back.
- **Chart order:** `KnittingSession.flat(cast_on_count, chart_rows)` takes rows right side up in right-side working order (cell 0 is the first stitch of a right-side row, i.e. the rightmost chart column). Wrong-side rows read the row backwards and work each cell's opposite. Row 1 is right side.
- **Graph:** `StitchGraph.is_in_the_round()`; each `Stitch` records `wrong_side`, and `type` is the physical action. The renderer draws the right-side appearance (`wrong_side_opposite` for wrong-side stitches).
- **Bind off:** `KnittingSession.BIND_OFF` may start at the start of any row/round in the knitting phase and is expected once the chart is knitted; stitches are rejected while binding off; the last loop moves the session to `FINISHED`. Bound-off loops are graph stitches (type `BIND_OFF`, one loop below) in a final row.
- **Yarn:** `Yarn` (colour + `Weight` FINGERING/WORSTED/BULKY → gauge 28×36, 18×24, 12×16 per 10 cm → `stitch_size()` in metres). Not yet attached to sessions or graph stitches; Pattern (ticket 05) and stripes will do that.
- **Flat layout:** right side faces +z, the cast-on runs +x, right-side rows run right to left as seen from the front. Garter is not shorter than stockinette yet (real garter has ~2× the row gauge); left for the art/look pass.
- Test runner takes an optional path filter: `... run_tests.gd -- <text>`.
