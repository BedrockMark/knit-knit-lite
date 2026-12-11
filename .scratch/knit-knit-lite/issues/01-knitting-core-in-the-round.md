# 01: Knitting core: cast on and knit in the round

**What to build:** The Godot 4.7 project (typed GDScript, GL Compatibility renderer) with a dependency-free headless test runner, and the first slice of the knitting core: the Stitch Type registry (knit, k2tog to start), a Knitting Session that works in the round (cast-on phase one loop per action, automatic round join, knitting rounds), and the Stitch Graph it produces. A beanie's body and crown can be knitted entirely through actions in tests. See spec: Modules 1, 3, 4; Testing Seam 1.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [x] Godot project opens in 4.7.2 with GL Compatibility; the Godot MCP tooling already in the repo keeps working
- [x] Test runner discovers `test_*` files, prints PASS/FAIL per test plus a total, fails on engine errors, exits non-zero on failure; runs headless from the command line (command documented in CLAUDE.md)
- [x] Stitch Type registry defines knit and k2tog with loops consumed/produced, RS/WS opposite and default shortcut
- [x] Knitting Session in the round: cast on N loops one action each, round joins after cast-on phase, knit and k2tog consume/produce loops correctly, physically impossible actions are rejected
- [x] Session exposes phase, round and stitch position, expected next action, Stitch Graph and action log
- [x] Stitch Graph records for each stitch its type, round, needle neighbour and 0–2 stitches below (2 for k2tog)
- [x] Test: knitting a scripted beanie (body + crown decreases) ends with the expected stitch count per round
- [x] Test: replaying the action log reproduces an identical session state

## Comments

**2026-12-10, implementation:** Done. Code in `src/knitting/`, tests in `tests/knitting/` (28 passing; run command in CLAUDE.md). Open points for later tickets:

- **Wrong-side decreases (ticket 03/04):** k2tog's wrong-side opposite is recorded as `p2tog`, and ssk's would be `ssp`; neither is among the seven v1 stitch types. A chart decrease on a wrong-side row therefore has no physical action in the registry. Decide: add p2tog/ssp, or restrict decreases to right-side rows in Design Mode.
- **Needle neighbour (ticket 02/03):** `Stitch.needle_neighbour` is the stitch made just before it (yarn order). In the round this is a helix: the first stitch of each round neighbours the last stitch of the previous round, and the join is encoded by round 1's first stitch (neighbour = last cast-on loop, below = cast-on loop 0). The relaxer should apply rest-width springs only between neighbours in the same round/row; flat work turns at row ends, so neighbours across rows are edge stitches, not side-by-side.
- **Expected action position (ticket 04/05):** `expected_action()` indexes the chart by loops made this round. That is correct while every stitch matches the chart; Deviations and "no stitch" cells need a separate chart-cell cursor.
- **Naming (ticket 03):** session and graph use round naming (`current_round`, `round_index`, `stitches_in_round`); flat work needs a row/round-neutral name or a row alias.
- **Setup (ticket 05):** sessions are built from `(cast_on_count, chart_rounds)`; replace with a Pattern and keep the factory per construction method.
