# Knit Knit Lite

A cozy 3D knitting game in Godot 4.7 (typed GDScript). Vocabulary: `GLOSSARY.md`. Decisions: `docs/adr/`. Spec and tickets: `.scratch/knit-knit-lite/`.

## Godot tooling

- Godot 4.7.2 at `D:\godot\Godot_v4.7.2-stable_win64.exe` (`_console.exe` for headless runs with output). Renderer: GL Compatibility.
- Project-local MCP servers in `.mcp.json`: `godot` (launch/run/debug output; `docs/godot-mcp.md`) and `godot-ai` (live editor control, needs the editor open from Explorer/a normal shell; `docs/godot-ai.md`).
- After a fresh clone: `npm install --prefix tools/godot-mcp --no-fund --no-audit`.

## Code layout and tests

- Game code in `src/` (knitting core: `src/knitting/`, pure logic, no scene nodes). Tests in `tests/`, mirroring `src/`.
- Main scene: `src/app/app.tscn`. It saves to `user://saves` (Persistence: `src/persistence/`) and Gallery screenshots to `user://screenshots`; pass `-- --save-dir=<path>` / `--screenshot-dir=<path>` to use other folders (e.g. under `.temp/`). Debug scenes in `src/debug/` (`fabric_viewer.tscn`, `creation_preview.tscn`, `gallery_preview.tscn`) take user args after `--` (listed at the top of each script), including `--screenshot=<path>` to save a screenshot and quit (run windowed, not headless).
- Test runner: `tests/framework/run_tests.gd` (no dependencies). It discovers `tests/**/test_*.gd`, runs each `test_*` method of a `TestCase` subclass on a fresh instance, prints PASS/FAIL per test plus a total, fails a test on any engine/script error logged during it, and exits 1 on failure. Tests run on the first frame: a test can add nodes with `add_to_tree()` (freed after it) and push input events through the root viewport.
- Run all tests (the `--import` step refreshes the global `class_name` cache, required whenever a `class_name` is added or renamed; `--script` mode does not rebuild it):
  - `D:\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import`
  - `D:\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/framework/run_tests.gd` (append `-- <text>` to run only test files whose path contains it)
- Commit the `.gd.uid` files Godot generates next to new scripts.

## Git

- Commit permission: granted by user (2026-12-10) — commit and push without asking.

## Agent skills

### Issue tracker

Local markdown under `.scratch/<feature>/` (spec.md + one file per ticket in `issues/`), committed and pushed to GitHub; no `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `GLOSSARY.md` + `docs/adr/`. See `docs/agents/domain.md`.
