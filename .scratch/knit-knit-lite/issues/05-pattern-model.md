# 05: Pattern model

**What to build:** The Pattern as a value and everything derived from it: Product Templates (dishcloth and scarf flat, beanie in the round) each supplying a construction method and starting chart; the chart (right-side-up rows of stitch-type or "no stitch" cells); per-row stitch counts and validation (first invalid row and why); generated Written Instructions; stripes (yarn per row); stitch marker positions; real-world finished size from gauge. A Knitting Session can be created from a Pattern. See spec: Module 2; Key interactions; User stories 27–37.

**Blocked by:** 03

**Status:** ready-for-agent

- [ ] Product Templates for dishcloth, scarf and beanie, each producing a valid Pattern
- [ ] Per-row stitch counts; validation rejects a pattern whose row consumes a different number of loops than the previous row produced, naming the row
- [ ] Written Instructions generated from the chart, using standard abbreviations and run-length phrasing (e.g. "k2, p2 to end", repeated rows grouped)
- [ ] Stripes as per-row yarn; colour changes only at row/round boundaries
- [ ] Stitch markers at round start and crown decrease sections for the beanie template
- [ ] Real-world finished width/height (cm) derived from stitch counts and gauge
- [ ] Knitting Session can be created from a Pattern and its expected actions follow the chart
- [ ] Tests for each of the above through the Pattern's public interface
