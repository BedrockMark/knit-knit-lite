# 07: Persistence

**What to build:** Saving and loading as versioned JSON in the user data folder. A Project (Pattern + action log) autosaves after every action and resumes by replaying the log; several Projects can be in progress at once and are listed in the main menu; Patterns can be saved, renamed and reopened; finished Products (Pattern, action log, yarns, Deviations) are saved and their shape recomputed on load. See spec: Module 8; User stories 22–23, 39, 52.

**Blocked by:** 06

**Status:** ready-for-agent

- [x] Every save format carries a version number; unknown or newer versions are rejected with a clear message, never a crash
- [x] Project autosaves after every accepted action and tink
- [x] Main menu lists Projects in progress; opening one resumes exactly where it stopped
- [x] Patterns can be saved, renamed, listed and reopened
- [x] Binding off saves the Product and removes the finished Project
- [x] Round-trip test: save a Project mid-row, load, continue → identical Stitch Graph to an uninterrupted run
- [x] Round-trip tests for Pattern and Product

## Comments

**2026-12-10, implementation:** Done. Screenshot: `docs/screenshots/07-main-menu.png` (three projects in progress, one from a newer version listed disabled with the reason, one product).

- **Persistence** (`src/persistence/`): `SaveFolder` keeps `patterns/`, `projects/`, `products/` under one folder (`user://saves`; the app takes `-- --save-dir=<path>`), one `<id>.json` per save, ids `0001`, `0002`... `SaveFormat` is the JSON codec; every document has `kind`, `version` (all at 1) and a display `title`. Chart rows and the action log are space-separated strings ("." = no stitch); colours are `[r, g, b]` floats (exact for float32). Loading never trusts the file: bad JSON, wrong kind, unknown or newer version (top level or the nested pattern), missing/invalid fields, unknown stitch types, unknittable patterns and actions the session rejects all give a `LoadResult` with a player-facing message.
- **Projects** are the pattern plus the action log, resumed by replaying it (`KnittingSession.apply_all`). The file stores the progress text as its title, so the menu lists projects without replaying (~4 ms per big file instead of ~450 ms).
- **Products** store pattern, action log, yarns (`Pattern.yarns()`: distinct row colours) and Deviations; the Stitch Graph is recomputed by replay and must end bound off. Deviations and yarns are the saved ones (spec: the product "remembers" them), not recomputed.
- **App flow:** a new project is saved at once; the Creation Mode screen emits `project_changed` after every accepted action and tink and the app autosaves it; binding off saves the Product and deletes the project. The menu lists projects from the folder (disabled with the reason if unreadable; a message if found damaged on opening). Progress text gains "binding off" and "bound off".
- **Safety:** each save is written to `<id>.json.partial` and moved over the file. Godot's move replaces in two steps on Windows, so opening the folder promotes a lone `.partial` (a crash mid-move) and drops one beside a save (a crash mid-write). An autosave that fails shows a red "Not saved!" on the Creation Mode screen until one succeeds. If the Product cannot be saved, the bound-off project is kept and opening it later saves the Product.
- **Cost** (15,000-stitch scarf, measured headless): autosave ~6.5 ms per stitch (encode ~2.6 ms, write + replace ~3.9 ms, the replace is the delete); ~4 ms on small projects. Not optimised further (user said not to pursue cost); a background writer or a cached pattern encoding would cut it if it matters.

**2026-12-10, review:** Standards and spec review run. Fixed: the move-over-file is not atomic on Windows (now recovered on opening, see above); a finished project could be autosaved and stranded if its Product failed to save; autosave failures were silent; Deviation actions in a product file were unchecked and a bad yarn colour was reported as a row colour; a stale doc comment on the menu; a test hard-coded id `0002`; project and product reading shared one "pattern + replay" step; the document header is built once; `apply_all` has its own core test; test file writes go through `TempFolder.write_file`. Left as is: `LoadResult.value` is a `RefCounted` cast by callers (GDScript has no generics); `save_*` return the id or "" while `rename_pattern` returns "" or the reason (both documented); `App._save_dir()` repeats the debug scenes' argument parsing; `Project.title()`/`Product.title()` delegate to the pattern for the UI. For later tickets: Freestyle (09) needs a way to save a session with no chart (a format change; v1 is unshipped, so just bump or extend it); the Gallery (10) may want the template in `SaveFolder.Entry` to list products without loading them; older format versions will need converting once a version 2 exists.
