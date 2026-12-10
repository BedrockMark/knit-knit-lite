# 01: Knitting core: cast on and knit in the round

**What to build:** The Godot 4.7 project (typed GDScript, GL Compatibility renderer) with a dependency-free headless test runner, and the first slice of the knitting core: the Stitch Type registry (knit, k2tog to start), a Knitting Session that works in the round (cast-on phase one loop per action, automatic round join, knitting rounds), and the Stitch Graph it produces. A beanie's body and crown can be knitted entirely through actions in tests. See spec: Modules 1, 3, 4; Testing Seam 1.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Godot project opens in 4.7.2 with GL Compatibility; the Godot MCP tooling already in the repo keeps working
- [ ] Test runner discovers `test_*` files, prints PASS/FAIL per test plus a total, fails on engine errors, exits non-zero on failure; runs headless from the command line (command documented in CLAUDE.md)
- [ ] Stitch Type registry defines knit and k2tog with loops consumed/produced, RS/WS opposite and default shortcut
- [ ] Knitting Session in the round: cast on N loops one action each, round joins after cast-on phase, knit and k2tog consume/produce loops correctly, physically impossible actions are rejected
- [ ] Session exposes phase, round and stitch position, expected next action, Stitch Graph and action log
- [ ] Stitch Graph records for each stitch its type, round, needle neighbour and 0–2 stitches below (2 for k2tog)
- [ ] Test: knitting a scripted beanie (body + crown decreases) ends with the expected stitch count per round
- [ ] Test: replaying the action log reproduces an identical session state
