## Fancy.ai 0.2.0

- Exam reviews move to a local SQLite archive and load when opened. Migration keeps the original library JSON as a rollback copy. Portable backups still include full reviews.
- The Dashboard can start from a compact snapshot. Question Bank filtering runs on a worker and reuses list delegates.
- Updated the Dashboard, Sets wizard, Question Bank, Simulator, Results, Analytics, and shared controls with the rounded Material 3 Expressive design. Icons use shared semantic sizes, and the interface bundles Cascadia Mono.
- Shortened overlay transitions and reduced repeated layout and entrance animations.

The Arch package and system Qt AppImage are for x86-64 Linux. The AppImage uses host Qt and SQLite. See the README for setup. For a lower-memory Dashboard, launch with `QT_QUICK_BACKEND=software`. This mode uses CPU rendering. GPU effects such as wallpaper blur require accelerated rendering.

Open Fancy.ai with the same database folder to migrate existing reviews. Keep the folder intact or use the full backup export to move it to another machine. The first startup builds the archive and Dashboard cache.
