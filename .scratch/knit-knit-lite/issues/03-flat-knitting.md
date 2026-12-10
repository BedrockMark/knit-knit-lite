# 03: Flat knitting

**What to build:** Flat construction end to end: cast on, rows worked back and forth with the work turning at each row end, purl, wrong-side rows where the expected key is the physical action (a chart knit cell on a wrong-side row is a purl), bind off, and yarn weight → gauge setting stitch rest size. A garter dishcloth relaxes into a flat, correctly sized square in the debug viewer. See spec: Modules 1, 3, 5, 7; Key interactions.

**Blocked by:** 02

**Status:** ready-for-agent

- [ ] Purl added to the Stitch Type registry with knit ↔ purl as RS/WS opposites
- [ ] Session supports flat construction: rows alternate right side / wrong side, row read in reverse on the wrong side, expected action translated to the physical action
- [ ] Bind-off phase: one action per stitch; binding off the last stitch moves the session to finished
- [ ] Yarn = colour + yarn weight; each yarn weight maps to a gauge (stitches and rows per 10 cm) that sets stitch rest size
- [ ] Relaxer lays out flat work from a plane; garter and stockinette swatches render in the debug viewer
- [ ] Tests: wrong-side expected actions, bind off to finished, swatch width/height match gauge within tolerance, bulkier yarn makes a larger swatch
