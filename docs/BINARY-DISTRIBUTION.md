# Linux binary distribution

The Arch package uses the system Qt installation. The AppImage bundles dynamically linked libraries and selected Qt QML modules. Extract it with `--appimage-extract` to inspect the files or replace the libraries with compatible builds. Its `usr/share/licenses` directory contains license notices. `usr/share/doc/fancy-ai/runtime-packages.txt` records the versions, upstream URLs and licenses of the Arch packages used.

Review the redistribution terms for the exact bundled dependencies before uploading an AppImage. Obtain corresponding sources and build recipes for the recorded package versions where required, including the AppImage runtime, and make those sources available with the release. The license text and package inventory alone do not supply the corresponding sources.

- [Arch Linux package sources and build recipes](https://gitlab.archlinux.org/archlinux/packaging/packages)
- [Qt source archives](https://download.qt.io/archive/qt/)
- [AppImage type-2 runtime source and release assets](https://github.com/AppImage/type2-runtime/releases/tag/20251108)

## System Qt AppImage

The public system Qt edition contains the application, desktop integration, and license notices. It uses the host's Qt libraries and plugins. Build it with `scripts/build-appimage.py --system-qt --runtime-license /path/to/runtime/LICENSE --appimagetool /path/to/appimagetool --runtime /path/to/runtime-x86_64`.

The release includes the pinned type-2 runtime sources and build instructions, including the libfuse 3.15.0 and squashfuse 0.5.2 source archives specified by the runtime build recipe.
