# 13: Stitch markers and needles in Creation Mode

**What to build:** Show what the Creation Mode screen (ticket 06) still leaves out of its user stories: stitch markers at the start of the round and between crown decrease sections, in the chart and on the work, and the needles holding the work in progress. See spec: User stories 3 and 19; Module 2 (stitch marker positions, built in ticket 05).

**Blocked by:** 06

**Status:** needs-triage

- [ ] Chart panel draws each stitch marker as a line between the cells it sits between, for every visible round
- [ ] The work shows a marker ring on the needle at each marker position, moving with decreases
- [ ] Needles drawn holding the live loops: two straight needles for flat work, a circular needle for work in the round
- [ ] Marker positions for every round are computed once per pattern, not per redraw (`Pattern.stitch_markers_in_round` walks all earlier rounds)
