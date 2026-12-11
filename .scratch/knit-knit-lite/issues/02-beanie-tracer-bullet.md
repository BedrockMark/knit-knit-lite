# 02: Beanie tracer bullet: relax and render

**What to build:** The Fabric Relaxer and a first Fabric Renderer with procedural placeholder stitch meshes, shown in a debug viewer scene. A scripted beanie knitted through the core (ticket 01) relaxes into a recognisable hat whose crown closes because of its decreases (ADR 0001). This is the project's highest-risk checkpoint. See spec: Modules 5, 6; Testing Seam 2; Further Notes.

**Blocked by:** 01

**Status:** ready-for-agent

- [x] Relaxer takes a Stitch Graph plus a rest stitch size and returns a frame (position, normal, along-row tangent) per stitch; work in the round starts from a cylinder layout
- [x] Relaxer supports full relaxation and incremental relaxation (warm start, a few iterations after each new stitch); deterministic for the same input
- [x] Stitch Mesh Library interface with one procedural placeholder mesh per stitch type; renderer draws one instanced batch per stitch type, tinted by yarn colour
- [x] Debug viewer scene shows the relaxed beanie with an orbit camera
- [x] Invariant tests: a plain tube stays cylindrical with circumference ≈ stitches × rest width; crown decreases shrink the top opening below a threshold; same input gives same output
- [x] Screenshot of the beanie captured (via Godot MCP) and shown to the user for a go/no-go; if no-go, record a fallback ADR (shape template for the beanie only)

## Comments

**2026-12-10, implementation:** Done except the go/no-go, which is the user's call. Screenshots: `docs/screenshots/02-beanie-side.png`, `docs/screenshots/02-beanie-top.png` (viewer: `src/debug/fabric_viewer.tscn`; Space re-knits stitch by stitch with incremental relaxation, F fully relaxes; `-- --screenshot=<path> --pitch=<deg>` saves a shot and quits). Code in `src/fabric/` (`FabricRelaxer`, `StitchFrame`, `StitchMeshLibrary`, `FabricRenderer`) and `src/view/orbit_camera.gd`; tests in `tests/fabric/`, shared knitted fixtures in `tests/fixtures/knitted.gd`.

- **Buckling:** with symmetric springs, the plain round just below each crown decrease is squeezed under its rest circumference and zigzags. Springs along the round now resist compression at only 5% of their stretch stiffness (`ROUND_GIVE`), which keeps rounds smooth; knitted fabric bunches along the round far more easily than it stretches.
- **Initial layout:** each complete round starts at the radius its stitch count implies, so a missed decrease (ticket 04) starts wider as well as relaxing wider.
- **Top hole:** the last 4 stitches leave a small opening, as on a real beanie before the tail is drawn through.
- **Incremental relaxation** moves only the last 2 rounds; older fabric is held fixed. Full relaxation is 300 Gauss-Seidel iterations over the whole graph (fine for a beanie; a 6000-stitch scarf will need profiling).
- **Construction method:** the relaxer assumes in the round; ticket 03 adds the flat layout.
- **Go/no-go:** user gave a go on the relaxed beanie (2026-12-10); no fallback ADR needed.
