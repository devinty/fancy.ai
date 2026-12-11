#!/usr/bin/env python3
"""Package a built fancy.ai executable and its Qt runtime as a Linux AppImage."""

import argparse
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
QML_MODULES = (
    "QML", "QtCore", "QtQml", "QtQuick/Controls", "QtQuick/Dialogs", "QtQuick/Effects",
    "QtQuick/Layouts", "QtQuick/Shapes", "QtQuick/Templates", "QtQuick/Window", "Qt/labs/folderlistmodel",
)
OPTIONAL_QML_MODULES = ("QtQuick/NativeStyle", "Qt/labs/platform", "Qt/labs/settings")
PLUGINS = {
    "platforms": ("libqxcb.so", "libqwayland.so", "libqwayland-egl.so", "libqwayland-generic.so",
                  "libqoffscreen.so", "libqminimal.so"),
    "wayland-graphics-integration-client": ("libqt-plugin-wayland-egl.so",),
    "wayland-shell-integration": ("*.so",),
    "wayland-decoration-client": ("*.so",),
    "xcbglintegrations": ("*.so",),
    "tls": ("libqopensslbackend.so", "libqcertonlybackend.so"),
    "imageformats": ("libqjpeg.so", "libqsvg.so", "libqgif.so", "libqwebp.so"),
}
REQUIRED_PLUGINS = {"libqxcb.so", "libqoffscreen.so", "libqwebp.so"}
WAYLAND_PLATFORMS = {"libqwayland.so", "libqwayland-egl.so", "libqwayland-generic.so"}
HOST_LIBRARIES = {
    "libc.so.6", "libm.so.6", "libpthread.so.0", "librt.so.1", "libdl.so.2", "libresolv.so.2",
    "libGL.so.1", "libGLX.so.0", "libEGL.so.1", "libGLdispatch.so.0", "libOpenGL.so.0", "libdrm.so.2", "libgbm.so.1",
}


def qt_path(qtpaths, key):
    return Path(subprocess.check_output([qtpaths, "--query", key], text=True).strip())


def bundle_dependencies(binary, plugins, qml, library_dir, qt_library_dir):
    objects = [binary, *plugins.rglob("*.so"), *qml.rglob("*.so")]
    paths = [str(qt_library_dir), os.environ.get("LD_LIBRARY_PATH", "")]
    env = dict(os.environ, LD_LIBRARY_PATH=":".join(filter(None, paths)))
    result = subprocess.run(["ldd", *objects], check=True, text=True, capture_output=True, env=env)
    missing = {line.strip() for line in result.stdout.splitlines() if "=> not found" in line}
    if missing:
        raise RuntimeError("Unresolved runtime dependencies: " + ", ".join(sorted(missing)))
    libraries = set()
    for name, source in sorted(set(re.findall(r"^\s+(\w\S*) => (/.*?) \(0x", result.stdout, re.MULTILINE))):
        if name not in HOST_LIBRARIES:
            shutil.copy2(source, library_dir / name)
            libraries.add(Path(source))
    return libraries


def include_notices(usr, files):
    """Record the Arch Linux source packages and copy their installed license texts."""
    license_dir = usr / "share/licenses"
    (license_dir / "fancy-ai").mkdir(parents=True)
    shutil.copy2(ROOT / "LICENSE", license_dir / "fancy-ai/LICENSE")
    for notice in (ROOT / "assets/fonts").glob("*-OFL.txt"):
        shutil.copy2(notice, license_dir / "fancy-ai" / notice.name)
    if shutil.which("pacman"):
        owners = subprocess.check_output(["pacman", "-Qoq", *map(str, sorted(files))], text=True)
        packages = sorted(set(owners.splitlines()))
        metadata = subprocess.check_output(["pacman", "-Qi", *packages], text=True)
        shared = Path("/usr/share/licenses")
        if (shared / "spdx").is_dir():
            shutil.copytree(shared / "spdx", license_dir / "spdx")
        for package in packages:
            if (shared / package).is_dir():
                shutil.copytree(shared / package, license_dir / package)
    elif shutil.which("dpkg-query"):
        paths = sorted({str(file.resolve()) for file in files})
        owners = subprocess.check_output(["dpkg-query", "--search", *paths], text=True)
        packages = sorted({owner for line in owners.splitlines()
                           for owner in line.split(": ", 1)[0].split(", ")})
        fields = r"${binary:Package}\t${Version}\t${source:Package}\t${source:Version}\t${Homepage}\n"
        metadata = subprocess.check_output(["dpkg-query", "-W", "-f=" + fields, *packages], text=True)
        for package in sorted({package.split(":")[0] for package in packages}):
            copyright_file = Path("/usr/share/doc") / package / "copyright"
            target = license_dir / package
            target.mkdir(exist_ok=True)
            shutil.copy2(copyright_file, target / "copyright")
        shutil.copytree("/usr/share/common-licenses", license_dir / "common-licenses")
    else:
        raise RuntimeError("Install pacman or dpkg-query to generate bundled runtime notices")

    directory = usr / "share/doc/fancy-ai"
    directory.mkdir(parents=True)
    (directory / "runtime-packages.txt").write_text(metadata, encoding="utf-8")
    shutil.copy2(ROOT / "docs/BINARY-DISTRIBUTION.md", directory)


def make_appdir(appdir, executable, qtpaths):
    usr = appdir / "usr"
    for name in ("bin", "lib", "qml", "plugins"):
        (usr / name).mkdir(parents=True, exist_ok=True)
    binary = usr / "bin/fancy.ai"
    shutil.copy2(executable, binary)
    subprocess.run(["strip", binary], check=True)

    qml_source = qt_path(qtpaths, "QT_INSTALL_QML")
    sources = set()
    qtquick = usr / "qml/QtQuick"
    qtquick.mkdir()
    for file in (qml_source / "QtQuick").iterdir():
        if file.is_file():
            shutil.copy2(file, qtquick / file.name)
            sources.add(file)

    for name in (*QML_MODULES, *OPTIONAL_QML_MODULES):
        source = qml_source / name
        if not source.is_dir():
            if name in OPTIONAL_QML_MODULES:
                continue
            raise RuntimeError(f"Required Qt QML directory is missing: {source}")
        shutil.copytree(source, usr / "qml" / name, ignore=shutil.ignore_patterns("designer", "*.a", "*.prl"))
        sources.update(file for file in source.rglob("qmldir"))

    plugins_source = qt_path(qtpaths, "QT_INSTALL_PLUGINS")
    copied_plugins = set()
    for category, patterns in PLUGINS.items():
        for pattern in patterns:
            for plugin in (plugins_source / category).glob(pattern):
                destination = usr / "plugins" / category
                destination.mkdir(exist_ok=True)
                shutil.copy2(plugin, destination)
                copied_plugins.add(plugin.name)
                sources.add(plugin)
    if REQUIRED_PLUGINS - copied_plugins:
        raise RuntimeError("Required Qt plugins are missing: " + ", ".join(sorted(REQUIRED_PLUGINS - copied_plugins)))

    if not WAYLAND_PLATFORMS & copied_plugins:
        raise RuntimeError("Qt Wayland platform plugin is missing")
    if "libqwayland-egl.so" not in copied_plugins and "libqt-plugin-wayland-egl.so" not in copied_plugins:
        raise RuntimeError("Qt Wayland EGL client integration plugin is missing")

    sources.update(bundle_dependencies(binary, usr / "plugins", usr / "qml", usr / "lib",
                                       qt_path(qtpaths, "QT_INSTALL_LIBS")))
    include_notices(usr, sources)
    (usr / "bin/qt.conf").write_text("[Paths]\nPrefix=..\nLibraries=lib\nPlugins=plugins\nQmlImports=qml\n")
    launcher = appdir / "AppRun"
    launcher.write_text("""#!/bin/sh
appdir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export LD_LIBRARY_PATH="$appdir/usr/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec "$appdir/usr/bin/fancy.ai" "$@"
""")
    launcher.chmod(0o755)
    install_desktop_metadata(appdir)


def install_desktop_metadata(appdir):
    shutil.copy2(ROOT / "packaging/fancy.ai.desktop", appdir / "fancy.ai.desktop")
    shutil.copy2(ROOT / "assets/icons/fancy.ai-logo.png", appdir / "fancy.ai.png")
    (appdir / ".DirIcon").symlink_to("fancy.ai.png")



def make_system_appdir(appdir, executable, runtime_license):
    """Package only Fancy.ai and use the host's Qt libraries and QML plugins."""
    binary = appdir / "usr/bin/fancy.ai"
    binary.parent.mkdir(parents=True)
    shutil.copy2(executable, binary)
    subprocess.run(["strip", binary], check=True)
    license_dir = appdir / "usr/share/licenses/fancy-ai"
    license_dir.mkdir(parents=True)
    shutil.copy2(ROOT / "LICENSE", license_dir)
    for notice in (ROOT / "assets/fonts").glob("*-OFL.txt"):
        shutil.copy2(notice, license_dir)
    shutil.copy2(runtime_license, license_dir / "AppImage-runtime.txt")
    launcher = appdir / "AppRun"
    launcher.write_text("""#!/bin/sh
appdir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
exec "$appdir/usr/bin/fancy.ai" "$@"
""")
    launcher.chmod(0o755)
    install_desktop_metadata(appdir)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build-dir", type=Path, default=ROOT / "build")
    parser.add_argument("--qtpaths", help="qtpaths executable from the Qt installation used for the build")
    parser.add_argument("--appimagetool", required=True, type=Path, help="local AppImage packaging tool")
    parser.add_argument("--runtime", required=True, type=Path, help="local type-2 AppImage runtime for the build architecture")
    parser.add_argument("--system-qt", action="store_true", help="use host Qt instead of bundling its runtime")
    parser.add_argument("--runtime-license", type=Path, help="upstream runtime notice required with --system-qt")
    parser.add_argument("--arch", default=os.uname().machine)
    options = parser.parse_args()
    if options.system_qt:
        if not options.runtime_license or not options.runtime_license.is_file():
            parser.error("--system-qt requires --runtime-license pointing to the upstream runtime notice")
    elif not options.qtpaths:
        parser.error("Bundled mode requires --qtpaths")
    build = options.build_dir.resolve()
    executable = build / "fancy.ai"
    if not executable.is_file():
        parser.error(f"Build fancy.ai before packaging: {executable}")
    tool = options.appimagetool.resolve()
    runtime = options.runtime.resolve()
    if not tool.is_file() or not runtime.is_file():
        parser.error("Both packaging tool and runtime must exist locally")
    command = [str(tool)]
    with tool.open("rb") as stream:
        header = stream.read(11)
    if header[8:11] == b"AI\x02":
        command.append("--appimage-extract-and-run")
    env = dict(os.environ, ARCH=options.arch)
    with tempfile.TemporaryDirectory(prefix="appimage-", dir=build) as temporary:
        stage = Path(temporary)
        appdir = stage / "FancyAi.AppDir"
        if options.system_qt:
            make_system_appdir(appdir, executable, options.runtime_license)
        else:
            make_appdir(appdir, executable, options.qtpaths)
            if options.runtime_license:
                shutil.copy2(options.runtime_license, appdir / "usr/share/licenses/fancy-ai/AppImage-runtime.txt")
        variant = "-system-qt" if options.system_qt else ""
        candidate = stage / f"fancy.ai-{options.arch}{variant}.AppImage"
        subprocess.run([*command, "--no-appstream", "--runtime-file", str(runtime),
                        "--mksquashfs-opt", "-processors", "--mksquashfs-opt", "4",
                        str(appdir), str(candidate)], env=env, check=True)
        destination = build / candidate.name
        candidate.replace(destination)
    print(destination)


if __name__ == "__main__":
    main()
