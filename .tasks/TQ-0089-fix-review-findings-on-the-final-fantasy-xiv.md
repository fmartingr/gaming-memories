---
id: TQ-0089
title: Fix review findings on the Final Fantasy XIV change
status: done
priority: normal
labels:
  - bug
  - component/frontend
  - component/backend
created: 2026-12-31T18:33:35+01:00
updated: 2026-12-31T18:33:35+01:00
---

Clear a default folder from the custom field when custom mode is cleared on platforms without folder grants. Keep a dot-only album name inside the platform folder. Restore unrelated toolchain changes.

---

## Notes

- 2026-12-31T18:33:35+01:00 — Both fixes have a test that failed first. flutter analyze is clean and 477 tests pass with 4 skipped. The task was filed after the edits. Restored pubspec.lock and GeneratedPluginRegistrant.swift; patch saved in the chat scratch directory.
