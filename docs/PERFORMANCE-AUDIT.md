# Fancy.ai performance audit

## Workload

Qt 6.12.1 on Arch Linux, with the offscreen QPA platform and Qt Quick software scene graph confirmed in scene graph logs. The benchmark used a 1450 × 880 logical window and an isolated 12,000-question synthetic bank. A timer drove 25 tab selections, a return to Question Bank, 37 search edits, and repeated settings menu activation. Frame intervals were sampled from QQuickWindow frameSwapped with continuous update requests. Search dispatch measures time spent setting the text and running synchronous handlers. It excludes worker completion and the time until the results are presented.

| Measurement | Original | Optimized |
| --- | ---: | ---: |
| Frame interval p50 | 5.29 ms | 5.21 ms |
| Frame interval p95 | 235.97 ms | 10.56 ms |
| Frame interval p99 | 408.24 ms | 19.43 ms |
| Longest measured frame interval | 585.98 ms | 22.44 ms |
| Search dispatch p50 | 276.63 ms | 0.13 ms |
| Search dispatch p95 | 430.18 ms | 0.30 ms |

The table uses separate runs without profiler recording. The instrumented runs measured p95 frame intervals of 260.68 ms before and 10.88 ms after. Samples include repeated rendering of unchanged frames. These are workload measurements in one environment. The p99 result exceeds the 60 Hz budget of 16.67 ms, and p95 exceeds the 120 Hz budget of 8.33 ms. Native display throughput is unverified.

## What changed

- QML Profiler identified synchronous Question Bank filtering and QML/native array conversion as the recurring stall. Filter scans now use a worker with one running request and at most one queued request. The worker returns row indices, and the UI discards superseded results. The question list reuses delegates, and only the current page is resolved to question objects.
- Mastery scans are shared across screens. Empty answer history bypasses bank scoring. Hidden batch metadata and unopened set drafts no longer scan the bank eagerly.
- Overlay timings use the existing MUI easing curves with a shorter 130 ms opening and 75 ms closing in spatial mode. Springs settle faster with more damping. Question map entrances and notification width animations were removed. Flashcard and AI motion stop when their views are hidden.

The remaining largest profiler ranges followed replacement of the synthetic bank. Simulator planning, dashboard and set statistics, and the initial native search snapshot still perform work on the GUI thread. Database persistence was outside this optimization. Provider dialogs were opened with isolated settings. A live AI request was outside the verification workload.

Verification included all top-level views, the set wizard, the active Simulator and results, menus and representative dialogs, and a large-bank check for exact search, coalesced edits and navigation to the final page. The normal and component gallery AppImage smoke tests and all three CTest checks passed.

[MUI transition reference](https://mui.com/material-ui/customization/transitions/)
