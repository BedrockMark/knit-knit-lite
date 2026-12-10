# godot-mcp (project-local setup)

[Coding-Solo/godot-mcp](https://github.com/Coding-Solo/godot-mcp) is an MCP server that lets Claude Code launch the Godot editor, run the project, read debug output, create scenes/nodes, and manage UIDs. In this project it is installed and registered **only for this project** — nothing is installed globally.

## What is installed, and where

| File / folder | Purpose |
|---|---|
| `tools/godot-mcp/package.json` | Pins `@coding-solo/godot-mcp` to `0.1.1` (deps: `@modelcontextprotocol/sdk`, `axios`, `fs-extra`). |
| `tools/godot-mcp/node_modules/` | The installed server (~local npm install). Git-ignored. |
| `tools/godot-mcp/.gdignore` | Stops the Godot editor from scanning/importing `node_modules` (the package ships a `godot_operations.gd`). |
| `.mcp.json` | Project-scope MCP config for Claude Code: runs `node tools/godot-mcp/node_modules/@coding-solo/godot-mcp/build/index.js` with `GODOT_PATH` set to `D:\godot\Godot_v4.7.2-stable_win64.exe`. |
| `.claude/settings.local.json` | `"enabledMcpjsonServers": ["godot", "godot-ai"]` — pre-approves the `.mcp.json` server so Claude Code does not prompt. |
| `.gitignore` | Added `/tools/godot-mcp/node_modules/`. |

Not used: `npx`, `npm -g`, `claude mcp add` (user scope), the global npm cache (install used a temporary cache in `.temp/` that was deleted afterwards). The server runs `godot_operations.gd` from inside `node_modules` via `--script`; it does not copy files into the Godot project.

Requirements already on this machine: Node ≥ 18 (have 24.13), Godot 4.7.2 at `D:\godot\Godot_v4.7.2-stable_win64.exe` (the non-console build; `_console.exe` would open an extra console window).

## Using it

Restart the Claude Code session (or start a new one) in this folder; the `godot` server's tools (`mcp__godot__*`) then appear: `launch_editor`, `run_project`, `get_debug_output`, `stop_project`, `get_godot_version`, `list_projects`, `get_project_info`, `create_scene`, `add_node`, `load_sprite`, `export_mesh_library`, `save_scene`, `get_uid`, `update_project_uids`. Set `"DEBUG": "true"` in `.mcp.json` for verbose server logs.

Verified 2026-12-10 (this project): server starts, lists all 14 tools, `get_godot_version` returns `4.7.2.stable.official`.

## Reinstalling after a fresh clone

`node_modules` is git-ignored, so run this from the project root:

```powershell
npm install --prefix tools/godot-mcp --no-fund --no-audit
```

## Enabling it in another Godot project (instructions for Claude)

Goal: same project-local layout, no global installs. In the target project root:

1. Create `tools/godot-mcp/package.json` with `"private": true` and dependency `"@coding-solo/godot-mcp": "0.1.1"` (check `npm view @coding-solo/godot-mcp version` for newer releases first).
2. Create an empty `tools/godot-mcp/.gdignore`.
3. Install with a throwaway cache so the global npm cache stays clean: `npm install --cache .temp/npm-cache --no-fund --no-audit` run inside `tools/godot-mcp`, then delete `.temp/npm-cache`.
4. Create (or merge into) `.mcp.json` at the project root with a `godot` server: `command` `node`, `args` `["tools/godot-mcp/node_modules/@coding-solo/godot-mcp/build/index.js"]` (relative path; Claude Code launches it from the project root), `env.GODOT_PATH` = that machine's Godot executable (find it from the user or project docs; on this machine use `D:\godot\Godot_v4.7.2-stable_win64.exe`), `env.DEBUG` = `"false"`.
5. Add `"godot"` to `enabledMcpjsonServers` in the project's `.claude/settings.local.json` (keep existing keys).
6. Add `/tools/godot-mcp/node_modules/` to `.gitignore`.
7. Smoke-test over stdio: pipe `initialize`, `notifications/initialized`, `tools/list`, and a `tools/call` of `get_godot_version` into `node <server path>` with `GODOT_PATH` exported; expect 14 tools and a version string.
8. Copy this document into the project's `docs/` and adjust paths; tell the user to restart Claude Code.

## Uninstalling (this project)

From the project root, remove the install folder:

```powershell
Remove-Item -Recurse -Force tools/godot-mcp
```

Then by hand:

- `.mcp.json`: delete the file (it only contains the `godot` server), or remove just the `godot` entry if other servers were added later.
- `.claude/settings.local.json`: remove `"godot"` from `enabledMcpjsonServers` (or the whole key).
- `.gitignore`: remove the `godot-mcp` comment and `/tools/godot-mcp/node_modules/` lines.
- `tools/`: delete it if now empty.
- This file, `docs/godot-mcp.md`.

## Uninstalling the global traces

Nothing was installed globally. The only possible global trace is Claude Code's own per-project record in `%USERPROFILE%\.claude.json`: under `projects` → `E:/GameDev/knit_knit_lite`, remove `"godot"` from `enabledMcpjsonServers` / `disabledMcpjsonServers` if present (only written there if you answered an MCP approval prompt). If you ever ran the upstream `npx @coding-solo/godot-mcp` or `claude mcp add godot …` instructions, also run `claude mcp remove godot -s user` and `npm cache clean --force`.
