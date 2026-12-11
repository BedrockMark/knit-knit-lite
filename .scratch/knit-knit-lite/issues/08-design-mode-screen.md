# 08: Design Mode screen

**What to build:** The Design Mode screen: pick a Product Template, edit the chart cell by cell (with "no stitch" cells appearing where decreases remove stitches), set cast-on count and rows/rounds, choose yarn and stripes, see live per-row stitch counts with the invalid row highlighted, read-only Written Instructions and real-world size, undo/redo, an instant full 3D preview of the finished product, save the Pattern, and "Knit this" to start a Creation Mode Project from it. See spec: Module 10 (Design Mode screen); User stories 27–41.

**Blocked by:** 05, 07

**Status:** ready-for-agent

- [x] Template picker creates a new Pattern from dishcloth, scarf or beanie
- [x] Chart editor sets a stitch type per cell from the available stitch types; "no stitch" cells shown in grey
- [x] Cast-on count and number of rows/rounds editable; chart resizes accordingly
- [x] Yarn (colour + yarn weight) and per-row stripes editable
- [x] Live per-row stitch counts; an invalid pattern highlights the offending row and cannot be saved as knittable or knitted
- [x] Read-only Written Instructions and real-world size update live
- [x] Undo/redo for chart edits
- [x] Preview button shows the fully relaxed product in 3D without knitting
- [x] Save/rename Pattern; "Knit this" opens a new Creation Mode Project with it

## Comments

**2026-12-10, implementation:** Done. Screenshots: `docs/screenshots/08-eyelet-chart.png` (an eyelet made as k2tog, then yo into its grey gap; every row still 30 sts), `08-invalid-round.png` (the invalid round outlined, Preview and Knit this disabled), `08-beanie-preview.png`.

- **Template picker:** the main menu now has two columns, Knit and Design; "New dishcloth/scarf/beanie pattern" opens Design Mode on a copy of that template's pattern, and "Your patterns" reopens saved ones.
- **PatternEditor** (`src/design/pattern_editor.gd`, the only tested seam; 25 tests): edits a copy of the pattern with snapshot undo/redo (200 steps; a drag is one step). Chart edits auto-shape (user's choice): when the row added up before the edit, a decrease takes the nearest plain stitch after it (it turns grey and its column goes grey up the chart), an increase fills the nearest grey cell or inserts a column, so the rows above stay valid. An eyelet is a decrease, then a yo into the gap. Painting "no stitch" or editing an already broken row does not rebalance, so the row can be left invalid on purpose. New stitches continue the row's repeat of knits and purls (e.g. ribbing); columns that end up all grey are dropped. Cast-on and rows/rounds resize the chart the same way; new flat rows repeat the row two below, new rounds knit into each loop.
- **Screen** (`src/design/design_mode_screen.gd`, `chart_editor_view.gd`): the chart draws only the rows and columns in view, with sticky swatches and "row / sts" labels on the right; the first invalid row is outlined in red and named in the status line. Stripes: click a row's swatch to give it the chosen colour. Written Instructions and the finished size refresh when a stroke ends (instructions take up to ~40 ms on the scarf). Ctrl+Z / Ctrl+Y / Ctrl+S; leaving with unsaved changes asks first.
- **Invalid patterns** can be saved (as drafts, so work is not lost) but cannot be previewed or knitted: Preview and Knit this are disabled.
- **Preview:** knits the pattern to the bind-off and fully relaxes it on a worker thread (`PreviewJob`): a full relax takes 0.8 s (dishcloth) to 4.7 s (scarf) in debug. Leaving while it runs lets it finish in the background.
- **Shared view code:** `ChartSymbols` (cell and symbol drawing) and `StageLighting` (lights and environment) are now used by both Creation and Design Mode; `Pattern.copy()` and `Pattern.round_colours()` added.
- **Debug scene:** `src/debug/design_preview.tscn` (`--template`, `--edits=row:col:cell,...`, `--cast-on`, `--rows`, `--preview`, `--screenshot`).

**2026-12-10, review:** Standards and spec review run. Fixed: an increase replacing a decrease could put its new stitch in the wrong column; fewer rows could leave an all-grey column; dragging a decrease repainted the grey cell it had just made; leaving during a preview froze the screen until the relax finished; the duplicated cell drawing and round colours; repeat/"continuing stitch" names. Left as is: the screens still each have their own `_label`/`_button`/`_panel` helpers and text colour (a shared UI kit fits ticket 12); `PatternEditor` counts loops itself rather than through `Pattern`; the save keeps its own "last saved JSON" to tell unsaved changes.
