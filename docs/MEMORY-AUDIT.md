# Fancy.ai memory audit

## Method

The baseline and optimized builds ran under Qt 6.12.1 on Linux with the offscreen software scene graph, a 1450 × 880 window and separate temporary data folders. The workload visited every main tab, added 12,000 synthetic questions with distinct long explanations, cycled tabs 100 times, started and finished an exam, and opened Analytics, Import and AI Studio. A separate run used a synthetic 7680 × 4320 JPEG as the Cover wallpaper.

Linux `smaps_rollup` supplied RSS, PSS, private clean and private dirty pages, anonymous and file-backed PSS, and swap. RSS includes shared libraries and other mapped pages. PSS apportions shared pages among the processes mapping them. Private memory below is the sum of private clean and dirty pages. No sampled stage used swap.

| Stage | RSS before → after | PSS before → after | Private before → after |
| --- | ---: | ---: | ---: |
| First window | 164.0 → 125.6 MiB | 118.3 → 80.2 MiB | 104.4 → 66.6 MiB |
| Idle, fresh library | 187.1 → 143.1 MiB | 140.5 → 97.0 MiB | 126.2 → 83.0 MiB |
| 12,000 questions, Dashboard | 364.9 → 214.7 MiB | 318.2 → 168.5 MiB | 303.8 → 154.4 MiB |
| 12,000 questions, Question Bank | 366.0 → 252.7 MiB | 319.3 → 206.5 MiB | 305.0 → 192.4 MiB |
| After 100 heavy tab switches | 367.3 → 264.7 MiB | 320.6 → 218.2 MiB | 306.2 → 203.9 MiB |
| Active exam | 367.6 → 268.9 MiB | 320.9 → 222.5 MiB | 306.5 → 208.2 MiB |
| Analytics and Import, after finishing | 418.9 → 274.9 MiB | 372.1 → 228.1 MiB | 357.6 → 213.8 MiB |
| Settled idle after the heavy workflow | 418.7 → 274.6 MiB | 372.1 → 228.1 MiB | 357.6 → 213.8 MiB |
| Idle with an 8K Cover wallpaper | 317.5 → 151.1 MiB | 268.9 → 103.2 MiB | 253.8 → 88.3 MiB |
| Heavy workflow with 8K wallpaper, final idle | 549.2 → 282.5 MiB | 500.6 → 234.4 MiB | 485.2 → 219.2 MiB |

## Allocation sources

- **QML object lifetime.** Main tabs instantiate on first visit. Stateful tabs retain their instance after that visit. Simulator landing, active session and results release their items when replaced. The backup, diagnostics and reset panels release their items after closing.
- **Question payloads.** Simulator planning and statistics use compact metadata. Exam start resolves selected IDs against the live bank. The search worker retains matching fields while explanations, choices and notes stay with their original question. Search and review lists reuse delegates.
- **Graphics.** Cover and Contain wallpapers decode to the screen size in device pixels. Tile and Center preserve native-pixel behavior. The optional blur effect is instantiated only when an image and supported blur are active. Graphics allocations on a native GPU remain unmeasured in this software-rendering environment.
- **AI.** Local and remote Qt network managers are created on first use. The managed request path released its reply after the mock completion. A live model process was outside the measurements.
- **QML heap.** The QML Profiler memory trace recorded a peak of 134.28 MiB before and 38.79 MiB after for its heap-chunk allocation counter. This counter covers QML-managed heap chunks. Native heap and graphics allocations lie outside it.

## Sustained check and remaining limits

A separate 78-second check visited all five tabs and opened and closed Storage & Diagnostics 100 times. Every close released the dialog instance. RSS was 182.0 MiB after 10 cycles, 184.4 MiB after 50, and 184.9 MiB after 100. Private memory increased by 0.45 MiB from 50 to 100 and settled at 122.9 MiB. This short run cannot rule out smaller or longer-lived leaks.

The reported 880 MB was outside these synthetic results. Large persisted banks and histories still load into the existing JSON-backed study model. Full SQLite-backed pagination and on-demand loading of persisted review details remain open work. The audit changed data passed between components and left the persistence format intact. Hardware GPU usage and long-run behavior with a real AI model remain unverified.

Verification covered main views, representative dialogs, a saved import reopened in a second process, exam start, pause, resume and results, and a successful mock AI completion. The three automated tests and both AppImage smoke tests passed.

[Qt image resource documentation](https://doc.qt.io/qt-6/qml-qtquick-image.html#sourceSize-prop)

## Saved review migration

A follow-up used an isolated copy of a library with 65 saved reviews. In the same offscreen environment, cold-start idle RSS fell from 696.2 to 294.5 MiB and PSS fell from 650.7 to 249.1 MiB after migration. The migration run itself sampled 469.5 MiB RSS. The old and post-migration measurements were sampled approximately half a second after window creation. This is a library-specific comparison. Native desktop idle and the 150 MiB target remain unverified for this library.

`library.json` retains attempt summaries and immutable review references. Review payloads live in SQLite. The SQLite transaction commits before the atomic replacement of the JSON manifest, so an interrupted update retains the previously published references. Portable exports still contain all review payloads. The migration keeps the original JSON locally for rollback. A portable export matched all 65 archived reviews, and a separate exam completion wrote a new review with a successful SQLite integrity check. The question bank and answer-history indexes still load from JSON.

## Dashboard-only startup

A validated Dashboard snapshot lets the app open directly to saved statistics. The full study model loads when the user enters another tab or opens a workflow that needs it. The cache is invalidated by changes to the library or answer-history file. A saved exam checkpoint always uses the full startup path. The cache can be regenerated from the existing study data.

A copied workspace with real study history measured 424 MiB RSS with the previous native Wayland build and 265 MiB RSS with cached startup and accelerated rendering. The cached AppImage measured 128 MiB RSS and 119 MiB PSS on the native Wayland software backend. The Linux launcher can select software rendering with `QT_QUICK_BACKEND=software`. Accelerated rendering supports GPU blur and may handle complex scenes more smoothly. The measurement applies to an idle Dashboard. Opening the bank, history, or an exam increases the active working set.
