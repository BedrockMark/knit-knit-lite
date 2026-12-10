# Knit Knit Lite

A cozy 3D knitting game in Godot 4.7 (typed GDScript). Vocabulary: `GLOSSARY.md`. Decisions: `docs/adr/`. Spec and tickets: `.scratch/knit-knit-lite/`.

## Godot tooling

- Godot 4.7.2 at `D:\godot\Godot_v4.7.2-stable_win64.exe` (`_console.exe` for headless runs with output). Renderer: GL Compatibility.
- Project-local MCP servers in `.mcp.json`: `godot` (launch/run/debug output; `docs/godot-mcp.md`) and `godot-ai` (live editor control, needs the editor open from Explorer/a normal shell; `docs/godot-ai.md`).
- After a fresh clone: `npm install --prefix tools/godot-mcp --no-fund --no-audit`.

## Agent skills

### Issue tracker

Local markdown under `.scratch/<feature>/` (spec.md + one file per ticket in `issues/`), committed and pushed to GitHub; no `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `GLOSSARY.md` + `docs/adr/`. See `docs/agents/domain.md`.
