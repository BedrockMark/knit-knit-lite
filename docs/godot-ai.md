# godot-ai (project-local setup)

[hi-godot/godot-ai](https://github.com/hi-godot/godot-ai) v4.5.3 connects Claude Code to the **running** Godot editor (46 tools: scenes, nodes, scripts, signals, UI, materials, animation, tests…). Chain: Claude Code → `godot-ai attach` (stdio bridge) → Python server (HTTP :8000, spawned by the editor plugin) → editor plugin (WebSocket :9500).

## What is installed, and where

| File / folder | Purpose |
|---|---|
| `addons/godot_ai/` | Editor plugin v4.5.3 (updated 2026-12-10 from v4.5.0 via the dock's **Update**). v4.5.0 was copied unchanged from the Ubet project (`E:\GameDev\Ubet\addons\godot_ai`), which installed it from the official release `godot-ai-v4-plugin.zip` (SHA-256 `742ab937…8a8e`, matched against the copy embedded in the release's checksummed `godot-ai-plugin.zip`). |
| `project.godot` → `[editor_plugins]` + `[autoload]` | Plugin enabled; `_mcp_game_helper` runtime autoload registered. |
| `.mcp.json` → `godot-ai` | Project-scope Claude Code entry. Same argv the plugin's dock **Configure** writes on Windows: `pythonw.exe -c <no-console bootstrap> uvx.exe … --exclude-newer <dependency_cutoff> … --from godot-ai==4.5.3 godot-ai attach --port 8000 --ws-port 9500`. `--from` and `--exclude-newer` must match `version` and `dependency_cutoff` in `addons/godot_ai/plugin.cfg`. |
| `.claude/settings.local.json` | `godot-ai` added to `enabledMcpjsonServers` (no approval prompt). |
| `.gitignore` | Ignores `/addons/.godot_ai_update/` (updater backups). |

Not project-local (by design of godot-ai, cannot be overridden on Windows):
- The Python server package `godot-ai==4.5.3` lives in uv's cache (prewarmed; 66 packages). The plugin clears `UV_CACHE_DIR` etc. when spawning, so a project-local cache is not possible.
- Rotating auth records go to `%LOCALAPPDATA%\godot-ai\capabilities\` (`GODOT_AI_CAPABILITY_DIR` is rejected on Windows).
- Editor-wide plugin settings (ports, `godot_ai/mcp_client_scope`) are Godot **Editor Settings**, stored in `%APPDATA%\Godot`.

Absolute paths in `.mcp.json` (machine-specific): `C:\Users\lbigj\.local\bin\uvx.exe` and uv's managed `cpython-3.12.12\pythonw.exe`. If uv or its Python is reinstalled/upgraded, regenerate the entry (see below).

## Using it

1. Open the project in Godot 4.7.2 **from Explorer / a normal shell** (`D:\Godot\Godot_v4.7.2-stable_win64.exe`). The plugin starts the server; the **Godot AI** dock should show it connected.
   - Do not launch the editor through the `godot` MCP server's `launch_editor` tool: Claude desktop runs its children inside an MSIX container that virtualizes `%LOCALAPPDATA%`, and the server then fails writing its capability record (`WinError 17`).
2. Start a new Claude Code session in this folder; `godot-ai` tools appear. They work only while the editor is open.

## Dock "Configure" — read before pressing

The dock's **Configure** defaults to **user** scope (`~/.claude.json`) and first removes `godot-ai` entries from every scope, including this `.mcp.json`. To keep it project-scoped: **Editor Settings → Plugins → `godot_ai/mcp_client_scope` = `project`**, then Configure (it runs `claude mcp add --scope project`, which rewrites the `.mcp.json` entry). Use this to regenerate the entry after a plugin update, uv/Python change, or port/telemetry change.

## Updating

Use the dock's **Update** button (signed, verified). Never extract a new zip over `addons/godot_ai/`. The Update does **not** touch `.mcp.json`: after any version update, set `--from godot-ai==<version>` and `--exclude-newer <dependency_cutoff>` from the new `plugin.cfg` (or re-run Configure as above), then restart Claude Code. Otherwise the attach bridge keeps launching the old server version.

Telemetry is on by default (anonymous); opt out in the dock, then Configure again.
