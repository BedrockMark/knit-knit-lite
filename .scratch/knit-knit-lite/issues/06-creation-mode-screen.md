# 06: Creation Mode screen

**What to build:** The playable knitting screen and a minimal main menu that opens it with a template pattern. The player knits one key press per stitch from the Stitch Palette, watching the 3D work in progress grow (incremental relaxation) with the chart's current stitch highlighted, a next-action hint, row/round and stitch counters, automatic turn at flat row ends and tink on Backspace. Binding off the last stitch produces a Product (kept in memory until ticket 07). No skipping exists anywhere. See spec: Module 10 (Creation Mode screen); User stories 1–21, 24; Testing Seam 3.

**Blocked by:** 04, 05

**Status:** ready-for-agent

- [ ] Main menu with an entry that starts a Creation Mode project from a chosen Product Template's pattern
- [ ] Stitch Palette lists the available stitch types with their shortcuts; key presses map through Godot input actions to session actions
- [ ] 3D work-in-progress view updates after every stitch using incremental relaxation; camera can orbit
- [ ] Chart panel highlights the current stitch; next-action hint shows the physical stitch (wrong side included)
- [ ] Row/round and stitch counters; flat work turns automatically with a short animation at each row end
- [ ] Backspace tinks; Deviations are visibly marked in the chart and on the work
- [ ] Final bind-off creates a Product and shows a completion state
- [ ] Seam 3 tests: synthetic key events drive cast on, knitting, tink and final bind-off, asserting on session state
- [ ] Frame rate stays smooth while knitting a full-size scarf (≥15,000 stitches) in the debug build
