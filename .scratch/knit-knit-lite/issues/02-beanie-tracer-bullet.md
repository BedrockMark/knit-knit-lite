# 02: Beanie tracer bullet: relax and render

**What to build:** The Fabric Relaxer and a first Fabric Renderer with procedural placeholder stitch meshes, shown in a debug viewer scene. A scripted beanie knitted through the core (ticket 01) relaxes into a recognisable hat whose crown closes because of its decreases (ADR 0001). This is the project's highest-risk checkpoint. See spec: Modules 5, 6; Testing Seam 2; Further Notes.

**Blocked by:** 01

**Status:** ready-for-agent

- [ ] Relaxer takes a Stitch Graph plus a rest stitch size and returns a frame (position, normal, along-row tangent) per stitch; work in the round starts from a cylinder layout
- [ ] Relaxer supports full relaxation and incremental relaxation (warm start, a few iterations after each new stitch); deterministic for the same input
- [ ] Stitch Mesh Library interface with one procedural placeholder mesh per stitch type; renderer draws one instanced batch per stitch type, tinted by yarn colour
- [ ] Debug viewer scene shows the relaxed beanie with an orbit camera
- [ ] Invariant tests: a plain tube stays cylindrical with circumference ≈ stitches × rest width; crown decreases shrink the top opening below a threshold; same input gives same output
- [ ] Screenshot of the beanie captured (via Godot MCP) and shown to the user for a go/no-go; if no-go, record a fallback ADR (shape template for the beanie only)
