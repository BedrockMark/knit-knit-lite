# 04: Full v1 stitch set, Deviations and tink

**What to build:** The remaining v1 stitch types (ssk, yo, m1L, m1R) through registry, session, relaxer and placeholder meshes; Deviations recorded whenever the physical stitch differs from the pattern's expected action; and tink, undoing the most recent action repeatedly. Deviations genuinely change the fabric: a missed decrease widens the crown, an extra yarn over adds a stitch and a hole. See spec: Modules 1, 3, 5; User stories 13–17.

**Blocked by:** 03

**Status:** ready-for-agent

- [ ] ssk, yo, m1L, m1R defined with loops consumed/produced, RS/WS equivalents, default shortcuts and placeholder meshes
- [ ] Relaxer handles increases (stitches with no stitch below) without artefacts
- [ ] Session records a Deviation (position, expected, actual) when an accepted stitch differs from the expected action; Deviations are cleared when tinked
- [ ] Tink undoes the last action (stitch, cast-on loop or bind-off), including across row/round boundaries, back to an empty needle
- [ ] Tests: knitting a k2tog where a knit is expected records a Deviation; tinking restores identical state to never having made it; a beanie with one missed crown decrease relaxes with a measurably wider top than the correct beanie
