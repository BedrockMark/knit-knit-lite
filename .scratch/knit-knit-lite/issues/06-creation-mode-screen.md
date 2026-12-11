# 06: Creation Mode screen

**What to build:** The playable knitting screen and a minimal main menu that opens it with a template pattern. The player knits one key press per stitch from the Stitch Palette, watching the 3D work in progress grow (incremental relaxation) with the chart's current stitch highlighted, a next-action hint, row/round and stitch counters, automatic turn at flat row ends and tink on Backspace. Binding off the last stitch produces a Product (kept in memory until ticket 07). No skipping exists anywhere. See spec: Module 10 (Creation Mode screen); User stories 1–21, 24; Testing Seam 3.

**Blocked by:** 04, 05

**Status:** ready-for-agent

- [x] Main menu with an entry that starts a Creation Mode project from a chosen Product Template's pattern
- [x] Stitch Palette lists the available stitch types with their shortcuts; key presses map through Godot input actions to session actions
- [x] 3D work-in-progress view updates after every stitch using incremental relaxation; camera can orbit
- [x] Chart panel highlights the current stitch; next-action hint shows the physical stitch (wrong side included)
- [x] Row/round and stitch counters; flat work turns automatically with a short animation at each row end
- [x] Backspace tinks; Deviations are visibly marked in the chart and on the work
- [x] Final bind-off creates a Product and shows a completion state
- [x] Seam 3 tests: synthetic key events drive cast on, knitting, tink and final bind-off, asserting on session state
- [x] Frame rate stays smooth while knitting a full-size scarf (≥15,000 stitches) in the debug build

## Comments

**2026-12-10, implementation:** Done. Screenshots: `docs/screenshots/06-main-menu.png`, `06-dishcloth-wrong-side.png` (turned work, a Deviation outlined in the chart and beaded on the work), `06-beanie.png`, `06-scarf.png`, `06-finished.png`. Debug scene `src/debug/creation_preview.tscn` opens a template pre-knitted (`--template=`, `--knit=`, `--deviate-at=`, `--tink=`, `--screenshot=`).

- **App flow:** `src/app/app.tscn` is the main scene: main menu → Creation Mode for the dishcloth, scarf or beanie template. Projects in progress are kept in memory (their screens, so the relaxed work survives) and listed under "Continue knitting"; finished Products are counted. Both go away on quit until ticket 07.
- **Input:** `KnittingInput` defines one Godot input action per stitch type from the registry (default shortcut), plus cast on (C), bind off (B) and tink (Backspace); actions already in the InputMap are left alone, so project.godot can remap them. Held keys do not repeat.
- **Screen:** 3D work fills the window behind the panels; flat work turns 180° over 0.4 s when the side being worked changes (tink back across a row end turns it back); the camera follows the newest stitch and orbits/zooms with the mouse. The chart scrolls to keep the current cell in view; worked cells are shaded, the current cell outlined in blue, Deviation cells in red; row numbers sit on the side each row is worked from.
- **Core additions:** `KnittingSession.current_cell()`, `Deviation.cell`, `Pattern.chart_column()` (worked cell → chart column); `StitchGraph` indexes rounds (`first_in_round`, `round_size`, `truncate`).
- **Performance** (15,000+ stitch scarf): tink now restores a checkpoint taken at each round start and replays at most one round (was a full replay, 328 ms → ~5 ms); the relaxer builds springs and frames only for the window of recent rounds; the renderer redraws only instances from the relaxer's `first_changed_id()`; the chart redraws its cells only when it scrolls. Measured windowed, vsync off, one stitch every frame: ~18 ms per frame knitting, ~7 ms idle, ~3.5 ms per key press. User accepted this as is (2026-12-10). Remaining cost if it matters later: the chart panel's ~550 drawn cells (~5 ms render CPU per frame).
- **Not done here:** stitch markers are not shown in the chart or on the work (ticket 05 has the model); camera follow is basic (ticket 12 refines it).

**2026-12-10, review:** Standards and spec review run. Fixed: Deviation beads no longer called "markers" (Stitch Marker means the needle ring); tink doc avoids "undo"; title and progress text moved onto `Project`; action names moved to `KnittingInput.action_name()`; `ChartView.show_project()` takes the Project; the stitch counter uses `KnittingSession.loops_left()` so it stays right after a missed decrease or an extra yarn over; tink-back tests now compare every Deviation field and also cover work in the round through the join. Left as is: chart symbols are matched in `ChartView` (new stitch types fall back to their abbreviation), per-key cost grows with the number of Deviations (fine at v1 sizes; user said not to pursue cost), UI colours and label helpers are repeated across screens (ticket 12's look-and-feel pass), the perf test asserts wall-clock budgets (generous: measured ~3 ms vs 8 ms allowed), a finished Product cannot be tinked (deliberate: it has already been handed on). Stitch markers and needles on screen are not covered by any ticket: filed as ticket 13.
