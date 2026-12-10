# 09: Freestyle

**What to build:** Creation Mode without a pattern. From the main menu the player picks a Product Template (for construction method), a cast-on count and a yarn, then knits any available stitch type in any order; no Deviations are ever flagged and there is no expected-action hint. Freestyle Projects save, resume and become Products like any other. See spec: Module 3 (Freestyle sessions); User stories 25–26.

**Blocked by:** 06

**Status:** ready-for-agent

- [ ] Main menu entry to start a Freestyle Project with template, cast-on count and yarn
- [ ] Session accepts any physically possible stitch type and records no Deviations
- [ ] Chart panel shows the stitches made so far instead of a target chart; no next-action hint
- [ ] Freestyle Projects autosave/resume and produce Products (once ticket 07 is done, this is covered by the same flow)
- [ ] Tests: freestyle session never reports Deviations; impossible actions still rejected
