# Desktop binary distribution

## Linux AppImage

CI builds separate x86-64 and AArch64 AppImages using Debian 13 on native runners. These bundles require a compatible x86-64 or AArch64 Linux host with glibc 2.41 or newer. Each AppImage bundles dynamically linked libraries and selected Qt QML modules. Extract it with `--appimage-extract` to inspect the files or replace the libraries with compatible builds. Its `usr/share/licenses` directory contains license notices. `usr/share/doc/fancy-ai/runtime-packages.txt` records the source and installed package versions. Local Arch Linux builds of the AppImage are also supported.

Review the redistribution terms for the exact bundled dependencies before uploading an AppImage. Obtain corresponding sources and build recipes for the recorded package versions where required, including the AppImage runtime, and make those sources available with the release. The license text and package inventory alone do not supply the corresponding sources.

- [Debian package sources and build recipes](https://sources.debian.org/)
- [Arch Linux package sources and build recipes](https://gitlab.archlinux.org/archlinux/packaging/packages)
- [Qt source archives](https://download.qt.io/archive/qt/)
- [AppImage type-2 runtime source and release assets](https://github.com/AppImage/type2-runtime/releases/tag/20251108)

## macOS Universal 2 DMG

The build deploys Qt into one application bundle, checks that its Mach-O binaries contain both `x86_64` and `arm64`, and smoke-tests the mounted disk image. CI uses ad hoc signing. For public distribution, sign the bundle with Developer ID and notarize the DMG.

## Windows MSI

CI produces separate native x64 and ARM64 installers with WiX. Each installs the application, Qt libraries and QML plugins, and the matching Visual C++ runtime. SQLite is linked from the verified [SQLite amalgamation](https://sqlite.org/download.html). CI installers are unsigned.

## Local system Qt AppImage

Build this variant with `scripts/build-appimage.py --system-qt --runtime-license /path/to/runtime/LICENSE --appimagetool /path/to/appimagetool --runtime /path/to/runtime-x86_64`. Use the AArch64 tool and runtime on ARM64. This variant requires the host's Qt libraries and plugins.
