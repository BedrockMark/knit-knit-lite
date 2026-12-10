# 07: Persistence

**What to build:** Saving and loading as versioned JSON in the user data folder. A Project (Pattern + action log) autosaves after every action and resumes by replaying the log; several Projects can be in progress at once and are listed in the main menu; Patterns can be saved, renamed and reopened; finished Products (Pattern, action log, yarns, Deviations) are saved and their shape recomputed on load. See spec: Module 8; User stories 22–23, 39, 52.

**Blocked by:** 06

**Status:** ready-for-agent

- [ ] Every save format carries a version number; unknown or newer versions are rejected with a clear message, never a crash
- [ ] Project autosaves after every accepted action and tink
- [ ] Main menu lists Projects in progress; opening one resumes exactly where it stopped
- [ ] Patterns can be saved, renamed, listed and reopened
- [ ] Binding off saves the Product and removes the finished Project
- [ ] Round-trip test: save a Project mid-row, load, continue → identical Stitch Graph to an uninterrupted run
- [ ] Round-trip tests for Pattern and Product
