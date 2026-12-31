---
id: TQ-0087
title: Add a Final Fantasy XIV source for in-game screenshots
status: done
priority: normal
labels:
  - feature
  - component/backend
  - component/frontend
created: 2026-12-31T18:09:04+01:00
updated: 2026-12-31T18:13:43+01:00
---

Collect the in-game screenshots that FINAL FANTASY XIV writes (ffxiv_DDMMYYYY_HHMMSS_mmm.png|jpg). Automatic default folders (Steam Proton, XIVLauncher, Windows Documents, macOS client, XIV on Mac) and a custom folder. Album PC/FINAL FANTASY XIV Online, shared with the Steam source. Steam overlay captures stay with the Steam source.

---

## Notes

- 2026-12-31T18:13:43+01:00 — Added FinalFantasyXivSource with automatic folders and a custom folder. Album PC/FINAL FANTASY XIV Online, shared with Steam, follows the Steam custom name for app 39210. capture_date reads the day-first ffxiv_ names. No bundled cover. Verified: analyze clean, 471 tests pass, real Proton folder imported 9 files into a temporary library, Linux debug build starts with temporary XDG_DATA_HOME. Not run on macOS or Windows.
