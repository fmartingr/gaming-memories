---
id: TQ-0090
title: 'Fix the Windows release job: unzip is missing on the runner'
status: done
priority: high
created: 2026-12-31T18:52:25+01:00
updated: 2026-12-31T19:01:28+01:00
---

The windows-2025 runner image has no unzip on PATH (actions/runner-images#15504). The pinned subosito/flutter-action needs it, so the Release run for v0.3.0 fails at Set up Flutter. v2.24.0 of the action extracts with tar.exe instead.

---

## Notes

- 2026-12-31T18:52:29+01:00 — Bumped flutter-action to v2.24.0 (65e5822) in ci.yml and release.yml. Not committed and not verified on a runner yet. A rerun of the v0.3.0 run uses the old workflow at the tag, so the fix needs a moved or a new tag.
- 2026-12-31T19:01:28+01:00 — Verified: CI passed, and release dry run 53012096115 passed on Linux, macOS and Windows.
