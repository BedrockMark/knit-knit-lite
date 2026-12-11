# 10: Gallery

**What to build:** The Gallery screen listing every saved Product. Selecting one shows it on a turntable the player can orbit, on the display stand for its template: beanie on a mannequin head, scarf hung over a rail with fixed folds (no cloth simulation), dishcloth laid flat. The player can take a screenshot and see the product's pattern, yarns and Deviations. See spec: Module 10 (Gallery screen); User stories 48–52.

**Blocked by:** 07

**Status:** ready-for-agent

- [x] Gallery lists saved Products with name and template
- [x] Product view: turntable rotation plus orbit camera
- [x] Display stands per template: mannequin head, rail, flat surface; products sit on them convincingly
- [x] Screenshot saved to the user data folder with a confirmation message
- [x] Info panel shows pattern name, yarns and Deviation count/positions

## Comments

**2026-12-11, implementation:** Done. Screenshots: `docs/screenshots/10-beanie-on-head.png`, `10-scarf-on-rail.png`, `10-dishcloth-deviation-screenshot.png` (a dishcloth with one Deviation marked, taken right after pressing Screenshot: the confirmation shows in the top bar). Debug scene: `src/debug/gallery_preview.tscn` (`--template=`, `--deviate-at=`, `--still`, `--mark-deviations`, `--press-screenshot`, `--screenshot=`).

- **Screen** (`GalleryScreen`): products newest first, listed as their name plus template unless the name already says it ("Bobble hat (beanie)", "Freestyle scarf"); a file whose header cannot be read is listed disabled with the reason, and one damaged further in (or empty) says why when chosen. The newest is shown on opening. Reached from the main menu ("Gallery: N products", or "Gallery: nothing yet") and from Creation Mode's bound-off panel ("See it in the Gallery"), which is not offered when the Product could not be saved.
- **Loading** (`ProductDisplayJob`): loading (replaying the action log), full relaxation and posing run on a worker thread (a scarf takes ~4 s), with "Knitting it again..." meanwhile. `PreviewJob` and it share `BackgroundJob` (poll, wait, abandon).
- **Display stands** (`DisplayStand` + `MannequinHead`, `DisplayRail`, `DisplayTable`): each poses the relaxed frames on its stand; the whole display stands on a turntable platter that turns slowly ("Stop turning"/"Turn"), the orbit camera on top. Tests check the product rests on its stand without passing through it and the display stands on the floor about the turntable axis.
  - Beanie: the head fills the hat (97% of its radius, mannequin proportions) and is raised until it meets the crown. **Decision:** the template beanie is 25 cm tall, so worn straight it would cover the face; its brim is folded up into a cuff (a fixed fold, wrong side out) so it ends near the brow, up to 35% of its height.
  - Scarf: hung over the rail from the middle of its length, cast-on half down the front right side out, with soft fixed folds that deepen as it hangs.
  - Dishcloth (and any other flat template): laid flat on a small round table, right side up, seen from higher above.
- **Info panel:** name; pattern (template, construction method); size; stitch count; each yarn (swatch and weight); Deviations count and positions ("Round 2, stitch 5: yo instead of k", the first 12 listed), with "Mark them on the product" drawing larger Deviation beads.
- **Screenshot** (`Screenshots`): hides the panels for one frame, saves `<name>_<date>_<time>.png` to `user://screenshots` (never over another) and shows "Screenshot saved: <full path>".
- **Seam:** `StitchFrames` (one frame per stitch) is now what the renderer draws; `FabricRelaxer` is one, and a stand's posed frames are another.
- **Listing:** saved files' listings carry their Product Template (`SaveFolder.Entry.template`), read from the document without loading it.

**2026-12-11, review:** Standards and spec review run. Fixed: an empty-chart pattern in a *project* file was reported as "empty" instead of damaged (the check is now products only); the Gallery is on the main menu before any product exists; "See it in the Gallery" hidden when the Product could not be saved (and saving into a missing products folder no longer logs an engine error); `Product.stitch_size()`; `SaveFolder.Entry` takes its arguments in `LoadResult`'s order; missing doc comments; the screenshot "could not be taken" message in the problem colour; a duplicated loop and two names. Left as is: the cuff on the mannequin head (unrequested; Deviations in the brim then show from the wrong side, still visible); screens keep their own `_panel`/`_button`/`_label` helpers, as the other screens do; tests find the stand by node name, as the app tests do; the real Screenshot button path (hide panels, grab the frame) is checked by eye with `gallery_preview.tscn --press-screenshot`, not by a test.
