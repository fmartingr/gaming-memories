---
id: TQ-0088
title: Ignore a leftover custom folder in automatic mode
status: done
priority: normal
labels:
  - bug
  - component/backend
created: 2026-12-31T18:29:35+01:00
updated: 2026-12-31T18:29:37+01:00
---

Hytale, Minecraft and Steam read the stored path in automatic mode, so on Linux and Windows they keep the custom folder after "Use custom folder" is cleared. In automatic mode a stored path counts only when it is one of the default candidates, which is what a macOS folder grant stores.

---

## Notes

- 2026-12-31T18:29:37+01:00 — Added automaticPaths() in source_paths.dart and used it in Hytale, Minecraft, Steam and Final Fantasy XIV. Removed the unused steamUserdata(). Reproduced with failing tests first, then 475 tests pass and analyze is clean. Behaviour change: a Windows Hytale setup that relied on the leftover path now gets 'No supported Hytale folder is configured.' because Windows has no default Hytale folder.
