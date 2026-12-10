# Spec: Knit Knit Lite v1

**Status:** ready-for-agent

Vocabulary follows `GLOSSARY.md`. Respect `docs/adr/0001-shape-emerges-from-stitch-structure.md`.

## Problem Statement

People who love knitting (or are curious about it) have no game that treats knitting as the real craft it is. Existing knitting-themed games reduce it to a progress bar or a colouring exercise: the stitches don't matter, a wrong stitch changes nothing, and the "product" is a pre-made picture. A player can't learn how a k2tog shapes a hat crown, can't enjoy the slow, meditative rhythm of working every stitch, and can't end up with a finished object that genuinely reflects what they did, mistakes included.

## Solution

A cozy, stylized 3D knitting game in which the fabric is built from real stitch structure. The player designs patterns on a chart in **Design Mode** (with an instant 3D preview), then knits them one stitch at a time in **Creation Mode**, pressing one key per stitch from the **Stitch Palette**. The finished **Product**'s 3D shape emerges from the stitches themselves: decreases close a hat crown, yarn weight sets the real size, and any **Deviation** from the pattern stays visible in the fabric unless the player **tinks** it out. A ladder of seven **Lessons** teaches techniques and unlocks stitch types; a **Sandbox** and **Freestyle** knitting allow free creation; finished products live in a **Gallery** for display.

v1 supports three products (dishcloth, scarf, beanie), two construction methods (flat, in the round), seven stitch types plus cast on and bind off, yarn colour and weight, and stripes.

## User Stories

### Creation Mode: knitting stitch by stitch

1. As a player, I want to knit a pattern one stitch at a time with a key press per stitch, so that I can enjoy the slow, meditative process of making something.
2. As a player, I want Creation Mode to never let me skip ahead, so that finishing a product feels earned and the process is the point.
3. As a player, I want to see my work in progress in 3D on the needles, growing with each stitch, so that I can watch the fabric take shape.
4. As a player, I want a Stitch Palette listing every stitch type I have unlocked, each with its keyboard shortcut, so that I always know which keys I can press.
5. As a player, I want default shortcuts that match knitting abbreviations (e.g. K for knit, P for purl), so that the controls are easy to remember.
6. As a player, I want the chart shown beside the work with the current stitch highlighted, so that I can follow the pattern like a real knitter.
7. As a player, I want a "next action" hint showing the physical stitch I should make now, so that I'm never stuck, especially on wrong-side rows.
8. As a player on a flat project, I want the key I press to be the physical action on the needle (so a chart "knit" cell on a wrong-side row is a purl), so that I learn to read charts the way real knitters do.
9. As a player, I want the work to turn automatically with a short animation at the end of each flat row, so that row changes feel natural without extra input.
10. As a player, I want a row (or round) counter and a stitch counter, so that I know where I am in the pattern.
11. As a player, I want to cast on one loop per key press, so that even the start of the project is part of the craft.
12. As a player, I want to bind off one stitch per key press, so that finishing a product is a deliberate final act.
13. As a player, I want pressing a stitch type that differs from the pattern to actually make that stitch, so that the game behaves like real knitting.
14. As a player, I want stitches that differ from the pattern marked as Deviations, so that I can notice mistakes.
15. As a player, I want to tink (un-knit) the most recent stitch, repeatedly, so that I can fix a mistake the way a real knitter would.
16. As a player, I want to be able to leave a Deviation in on purpose, so that a happy accident can become part of my product.
17. As a player, I want Deviations to genuinely change the product (a missed decrease leaves a bulge, an extra yarn over leaves a hole), so that the result is honest.
18. As a player knitting a hat, I want the round to join automatically after casting on, so that I can start knitting in the round straight away.
19. As a player knitting in the round, I want stitch markers to show the start of the round and the crown decrease sections, so that I can keep my place.
20. As a player, I want each stitch to make a soft, satisfying sound and a short animation, so that the rhythm feels cozy.
21. As a player, I want the camera to follow the active stitch and to let me orbit the work, so that I can admire progress.
22. As a player, I want my project saved after every stitch, so that I can stop at any point and pick it up later without losing anything.
23. As a player, I want several projects in progress at once, so that I can switch between them like real knitters do.
24. As a player, I want binding off the final stitch to turn the project into a finished product in my Gallery, so that my work has a destination.
25. As a player, I want to knit Freestyle (no pattern) by choosing a Product Template, cast-on count and yarn, so that I can improvise.
26. As a player knitting Freestyle, I want any unlocked stitch type to be accepted with no Deviations flagged, so that improvisation isn't punished.

### Design Mode: patterns

27. As a player, I want to start a new pattern by picking a Product Template (dishcloth, scarf, beanie), so that construction method and a sensible starting chart are set up for me.
28. As a player, I want to edit the chart cell by cell, choosing a stitch type for each cell, so that I can design my own textures.
29. As a player, I want to set the cast-on count and number of rows/rounds, so that I can size the product.
30. As a player, I want grey "no stitch" cells to appear where decreases remove stitches, so that the chart reads like a real knitting chart.
31. As a player, I want a live stitch count for every row/round, so that I can see the effect of my increases and decreases.
32. As a player, I want the game to block a pattern whose stitch counts don't add up, with the offending row highlighted, so that I can't create an un-knittable pattern.
33. As a player, I want to see the pattern's Written Instructions generated from the chart (e.g. "k2, p2 to end"), so that I learn to read real patterns.
34. As a player, I want Written Instructions to be read-only, so that the chart stays the single source of truth.
35. As a player, I want to choose a yarn (colour and yarn weight), so that I can control the look and size of my product.
36. As a player, I want to add stripes by changing yarn colour at the start of a row/round, so that I can make striped products.
37. As a player, I want to see the product's real-world size (in cm) derived from yarn weight and stitch counts, so that I understand gauge.
38. As a player, I want to skip straight to an instant 3D preview of the finished product, so that I can iterate on a design without knitting it.
39. As a player, I want to save, rename and reopen my patterns, so that I can build a pattern library.
40. As a player, I want a "Knit this" action that starts a new Creation Mode project from the pattern, so that design flows into making.
41. As a player, I want undo/redo while editing the chart, so that experimentation is safe.

### Lessons and progression

42. As a new player, I want a ladder of seven lessons, so that I learn knitting step by step: (1) cast on, knit, bind off — garter dishcloth; (2) purl — stockinette swatch; (3) k2p2 ribbing — scarf; (4) stripes — striped scarf; (5) knitting in the round — tube; (6) decreases (k2tog, ssk) — beanie crown; (7) increases and yarn overs — eyelet dishcloth.
43. As a player in a lesson, I want guidance text tied to where I am in the pattern, so that I'm taught exactly what I need when I need it.
44. As a player, I want lessons to be played in Creation Mode with a fixed pattern, so that I learn by doing.
45. As a player, I want completing a lesson to unlock its stitch types and techniques for the Stitch Palette, Design Mode and Sandbox, so that my toolkit grows as I learn.
46. As a player, I want a lesson's product to go into my Gallery, so that even practice pieces are kept.
47. As a player, I want the Sandbox to let me design and knit anything with everything I've unlocked, so that I can be creative at my own pace.

### Gallery

48. As a player, I want a Gallery of all my finished products, so that I can see everything I've made.
49. As a player, I want to view each product on a turntable and orbit around it, so that I can admire it from every angle.
50. As a player, I want hats shown on a mannequin head, scarves hung over a rail and dishcloths laid flat, so that each product is displayed naturally.
51. As a player, I want to take a screenshot of a product, so that I can share what I made.
52. As a player, I want each product to remember its pattern, yarn and Deviations, so that I can see how it was made.

### Look and feel

53. As a player, I want a stylized, cozy look with chunky, clearly readable stitches, so that the fabric's structure is visible and pleasant.
54. As a player, I want garter, stockinette and ribbing to look visibly different, so that techniques are recognisable.

## Implementation Decisions

### Stack

- **Engine**: Godot 4.7 (4.7.2 stable is installed on the dev machine at `D:\godot\`), **typed GDScript** throughout (no untyped declarations). C# is ruled out because it blocks a future web export.
- **Renderer**: GL Compatibility, to keep a future web export possible. Stylized art does not need Forward+.
- **Target**: Windows desktop, mouse and keyboard. Web export and touch are later.
- **Tooling**: project-local Godot MCP servers (godot-mcp for launch/run/debug output; godot-ai for live editor control) are set up before implementation starts; see the project's Godot MCP doc.

### Modules (deep modules, small interfaces)

1. **Stitch Type registry** — the single definition of each stitch type: abbreviation, default shortcut, how many loops it consumes from the left needle and produces on the right (knit/purl 1→1, k2tog/ssk 2→1, yo/m1L/m1R 0→1), its right-side/wrong-side opposite (knit ↔ purl; the others map to their wrong-side equivalents), its rest-size factors for the relaxer, and the lesson that unlocks it. Adding a stitch type touches only this module plus its mesh.

2. **Pattern** — a value describing what to make: Product Template, construction method (flat or in the round), cast-on count, chart (rows of cells; each cell a stitch type or "no stitch"), yarn per row (stripes), and stitch marker positions. Derived, read-only views: per-row stitch counts, validation result (first invalid row and why), Written Instructions, and finished real-world dimensions (from gauge). The chart is always stored right-side-up; wrong-side translation happens in the Knitting Session, not in the Pattern.

3. **Knitting Session** (the knitting core; pure logic, no scene nodes) — the heart of the game. Created from a Pattern (or Freestyle setup: template, cast-on count, yarn). Interface, conceptually:
   - apply an action (cast-on loop, a stitch type, bind-off stitch) → result (accepted / rejected as not physically possible, e.g. k2tog with one loop left)
   - tink → undo the most recent action
   - the expected next physical action (accounting for right/wrong side), current phase (casting on / knitting / binding off / finished), row/round and stitch position
   - the Stitch Graph and the list of Deviations
   - the action log
   A session is fully determined by its Pattern plus its action log: replaying the log reproduces identical state. Freestyle sessions never produce Deviations.

4. **Stitch Graph** — the fabric as data: each stitch records its stitch type, yarn, row/round index, side worked (RS/WS), its neighbour on the needle, and the 0–2 stitches below it that it was pulled through (0 for cast-on loops and increases, 2 for decreases). It is the only input to the relaxer and the renderer.

5. **Fabric Relaxer** — turns a Stitch Graph plus gauge into a 3D frame (position, outward normal, along-row tangent) per stitch, per ADR 0001. Springs between needle neighbours (rest width) and between each stitch and the stitch(es) below (rest height), plus a smoothness term; a decrease pulls its two parent stitches together. Initial layout: a plane for flat work, a cylinder for work in the round. Must support **incremental** relaxation (warm start, a few iterations per new stitch) for Creation Mode and **full** relaxation for Design Mode preview and the Gallery. Deterministic for the same input.

6. **Fabric Renderer** — draws a relaxed Stitch Graph: one instanced mesh batch per stitch type, instances placed on each stitch's frame and tinted with its yarn colour. Stitch meshes come from a **Stitch Mesh Library** with one mesh per stitch type behind a single interface, so procedural placeholder meshes (first) can be swapped for Blender-modelled meshes (art pass) without touching anything else.

7. **Yarn & Gauge** — yarn = colour + yarn weight. Each yarn weight maps to a gauge (stitches and rows per 10 cm; e.g. fingering ~28×36, worsted ~18×24, bulky ~12×16), which sets stitch rest size, so the same pattern in bulkier yarn makes a bigger product.

8. **Persistence** — saves Patterns, Projects and Products as versioned JSON in the user data folder. A Project is saved as its Pattern plus action log (autosaved after every action) and restored by replaying. A Product stores its Pattern, action log, yarns and Deviations; its shape is recomputed on load. Every save format carries a version number.

9. **Progression** — the seven Lessons (each a fixed Pattern plus guidance steps keyed to row/stitch positions) and the unlock state. The Stitch Palette, Design Mode stitch choices and Sandbox all ask Progression which stitch types are unlocked.

10. **Screens** —
   - **Main menu**: Lessons, Sandbox (Design Mode / Freestyle), Projects in progress, Gallery.
   - **Creation Mode screen**: 3D work-in-progress view, chart panel with current stitch highlighted, next-action hint, Stitch Palette with shortcuts, row/stitch counters, lesson guidance when in a lesson. Key presses map through Godot's input actions to Knitting Session actions. Tink defaults to Backspace.
   - **Design Mode screen**: template picker, chart editor with live counts and validation, yarn and stripe controls, read-only Written Instructions, real-world size, instant 3D preview, save, Knit this.
   - **Gallery screen**: product list, turntable with display stands (mannequin head, rail, flat surface), screenshot.

### Key interactions

- Wrong-side rows: the session translates each chart cell to its wrong-side physical action and reads the row in reverse; the expected-action hint and Deviation check both use the physical action.
- In the round there are no wrong-side rows; every round is worked right-side, and the round joins automatically after the cast-on phase.
- Stripes are a per-row yarn assignment; colour changes only at row/round boundaries.
- Validation: a pattern is knittable only if each row's consumed loops equal the previous row's produced loops (cast-on count for row 1).

## Testing Decisions

- **Good tests** test external behaviour through the seams below, never internals (no asserting on spring arrays or private fields).
- **Runner**: a small project-local test runner with no dependencies (a base test-case class with assertions plus a headless runner script that discovers `test_*` files, prints one PASS/FAIL line per test and a total, and exits non-zero on failure; it also fails a test on any engine error logged during it). Run with Godot headless from the command line. Reference: the user's other Godot project `E:\GameDev\Ubet` uses this pattern (`tests/run_tests.gd`, `tests/test_case.gd`).
- **Seam 1 — Knitting core (primary)**: build a Pattern, feed a Knitting Session a sequence of actions, assert on stitch counts, phase, expected action, Deviations, Stitch Graph shape (parents per stitch, rows) and replay determinism. Covers validation, Written Instructions, wrong-side translation, tink, Freestyle.
- **Seam 2 — Fabric Relaxer invariants**: relax graphs produced via Seam 1 and assert shape properties, not coordinates: a plain tube stays cylindrical with circumference ≈ stitches × rest width; crown decreases shrink the top opening below a threshold; a flat swatch's width and height match gauge within tolerance; a missing decrease measurably widens the crown; results are deterministic.
- **Seam 3 — Creation Mode input**: instantiate the Creation Mode screen with a session, send synthetic key events, assert the session state (stitches made, tink, phase changes, product created on final bind-off).
- **Persistence**: round-trip tests: save a project mid-row, load, continue → identical Stitch Graph to an uninterrupted run; old/unknown versions are rejected cleanly.
- Rendering and look are verified by eye (screenshots via the Godot MCP tools), not by automated tests.

## Out of Scope

- Cables, slipped stitches, short rows, picking up stitches, seaming.
- Colorwork (stranded, intarsia); only stripes.
- Socks, mittens, sweaters and any product beyond dishcloth, scarf, beanie.
- Double-pointed needles, knitting looms, knitting machines, finger/arm knitting, crochet.
- English vs Continental hand styles.
- Yarn fiber types (wool, cotton) and their drape.
- Cloth simulation for display (scarves hang with fixed folds).
- Any economy (selling, buying yarn, commissions).
- Touch/tablet controls and the web export (kept possible, not built).
- Frogging (ripping back many rows at once) — tink only.

## Further Notes

- **Highest risk first**: the first build milestone is a tracer bullet — a beanie (stockinette tube + crown decreases) knitted through the core and relaxed into a recognisable hat. If the relaxer cannot achieve this, fall back to a shape template for that product only (ADR 0001) and record it.
- **Performance budget**: a scarf can exceed 15,000 stitches; instanced rendering and incremental relaxation are required, not optional.
- **Art pass**: placeholder procedural stitch meshes first; later replace them with Blender-modelled meshes (Blender MCP is available) through the Stitch Mesh Library.
- Garter's vertical compression and ribbing's horizontal pull-in are desirable and should come from stitch rest-size factors where cheap; exact realism is not required for v1.
