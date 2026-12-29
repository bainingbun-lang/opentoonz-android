import shlex
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path.home() / "fca-v3"))
from fca.engine import qtapk, sdlapk

ROOT = Path.home() / "fca-deps/opentoonz"
OBJ, QT, OUT = ROOT / "obj", ROOT / "qt/5.15.2/android", ROOT / "apk"
SYSROOT = Path.home() / "fca-deps/ndk/sysroot"
ABI = "arm64-v8a"
TRIPLE = SYSROOT / "usr/lib/aarch64-linux-android"
PACKAGE = "org.fca.opentoonz"


def output_of(*command, cwd=None) -> str:
    return subprocess.run([str(p) for p in command], cwd=cwd, check=True, text=True, capture_output=True).stdout


def run(*command) -> None:
    subprocess.run([str(p) for p in command], check=True)


def needed(library: Path) -> list[str]:
    lines = output_of("llvm-readelf", "-d", library).splitlines()
    return [line.split("[")[1].rstrip("]") for line in lines if "(NEEDED)" in line]


shutil.rmtree(OUT, ignore_errors=True)
native = OUT / "native"
native.mkdir(parents=True)

line = output_of("ninja", "-t", "commands", "bin/OpenToonz", cwd=OBJ).splitlines()[-1]
words = shlex.split(line.removeprefix(": && ").split(" && ")[0])
main = native / f"libOpenToonz_{ABI}.so"
subprocess.run(sdlapk.shared_link(words, ["-lEGL"], str(main)), cwd=OBJ, check=True)

# helper programs OpenToonz runs; Qt reports the library folder as the application's
for helper in ("lzocompress", "lzodecompress"):
    shutil.copy2(OBJ / "bin" / helper, native / f"lib{helper}.so")
plugins = [p for kind in ("platforms", "imageformats", "iconengines", "audio", "mediaservice")
           for p in sorted((QT / "plugins" / kind).glob(f"*_{ABI}.so"))]
for plugin in plugins:
    shutil.copy2(plugin, native)
search = (OBJ / "lib/opentoonz", QT / "lib", ROOT / "prefix/lib", TRIPLE)
pending = [main, *(native / p.name for p in plugins)]
while pending:
    for name in needed(pending.pop()):
        if (native / name).exists() or (TRIPLE / "28" / name).exists():
            continue
        source = next((folder / name for folder in search if (folder / name).exists()), None)
        if source is None or not name.endswith(".so"):
            raise SystemExit(f"cannot bundle {name}")
        shutil.copy2(source, native / name)
        pending.append(native / name)
for library in native.glob("*.so"):
    library.chmod(0o755)
    run("llvm-strip", "--strip-unneeded", library)


def redirect(library: Path, names: tuple[str, ...]) -> None:
    """Rename imports of a Qt library (first letter to t) so that libctxhook answers them."""
    headers = output_of("llvm-readelf", "-S", "-W", library).splitlines()
    fields = next(line for line in headers if " .dynstr " in line).split("]")[1].split()
    start, size = int(fields[3], 16), int(fields[4], 16)
    code = bytearray(library.read_bytes())
    for name in names:
        old = b"\0" + name.encode() + b"\0"
        if code[start - 1:start + size].count(old) != 1:
            raise SystemExit(f"cannot redirect {name} in {library.name}")
        at = code.index(old, start - 1) + 1
        code[at] = ord("t")
    library.write_bytes(code)
    run("patchelf", "--add-needed", "libctxhook.so", library)


# Qt switches contexts and framebuffers behind gl4es's back
shutil.copy2(ROOT / "prefix/lib/libctxhook.so", native)
redirect(native / f"libplugins_platforms_qtforandroid_{ABI}.so", ("eglMakeCurrent", "eglDestroyContext"))
redirect(native / f"libQt5Gui_{ABI}.so", ("glBindFramebuffer", "glGenFramebuffers", "glDeleteFramebuffers"))

plugin_names = {p.name for p in plugins}
qt_libs = [p.name[3:-3] for p in native.glob("*.so") if p.name not in plugin_names and p != main]
qt_libs.sort(key=lambda n: (n != "c++_shared", n != "Qt5Core_" + ABI, n != "Qt5Gui_" + ABI, not n.startswith("Qt5"), n))
qt_libs = [n for n in qt_libs if n == "c++_shared" or n.startswith("Qt5")]


def array(name: str, items: list[str]) -> str:
    body = "".join(f"<item>{ABI};{item}</item>" for item in items)
    return f'<array name="{name}">{body}</array>'


values = OUT / "res/values"
values.mkdir(parents=True)
(values / "libs.xml").write_text("<resources>" + array("qt_libs", qt_libs) + array("bundled_libs", [])
                                 + array("load_local_libs", [":".join(sorted(plugin_names))]) + "</resources>")
icons = OUT / "res/drawable"
icons.mkdir()
shutil.copy2(ROOT / "src/toonz/sources/xdg-data/io.github.OpenToonz.png", icons / "icon.png")


def meta(name: str, value: str, kind: str = "value") -> str:
    return f'<meta-data android:name="android.app.{name}" android:{kind}="{value}"/>'


manifest = OUT / "AndroidManifest.xml"
manifest.write_text(f"""<?xml version="1.0"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="{PACKAGE}"
    android:versionCode="1" android:versionName="1.7-android1">
  <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE"/>
  <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="29"/>
  <application android:requestLegacyExternalStorage="true" android:name="org.qtproject.qt5.android.bindings.QtApplication" android:label="OpenToonz"
      android:icon="@drawable/icon" android:hardwareAccelerated="true" android:extractNativeLibs="true"
      android:largeHeap="true">
    <activity android:name="org.fca.opentoonz.Main" android:exported="true"
        android:screenOrientation="sensorLandscape" android:launchMode="singleTop"
        android:theme="@android:style/Theme.DeviceDefault.NoActionBar.Fullscreen"
        android:configChanges="orientation|uiMode|screenLayout|screenSize|smallestScreenSize|layoutDirection|locale|fontScale|keyboard|keyboardHidden|navigation|mcc|mnc|density">
      <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
      </intent-filter>
      {meta("lib_name", "OpenToonz")}
      {meta("qt_libs_resource_id", "@array/qt_libs", "resource")}
      {meta("bundled_libs_resource_id", "@array/bundled_libs", "resource")}
      {meta("load_local_libs_resource_id", "@array/load_local_libs", "resource")}
      {meta("use_local_qt_libs", "1")}
      {meta("bundle_local_qt_libs", "1")}
      {meta("static_init_classes", "org.qtproject.qt5.android.multimedia.QtMultimediaUtils")}
      {meta("extract_android_style", "none")}
    </activity>
  </application>
</manifest>
""")

assets = OUT / "assets"
shutil.copytree(ROOT / "src/stuff", assets / "stuff")
# aapt2 drops hidden files, and with them the folders that hold nothing else
for keep in assets.rglob(".gitkeep"):
    keep.rename(keep.with_name("gitkeep"))

platform_jar = qtapk.deps() / "android.jar"
jars = [QT / "jar/QtAndroid.jar", QT / "jar/QtMultimedia.jar"]
classes, dex = OUT / "classes", OUT / "dex"
dex.mkdir()
sources = [*(QT / "src/android/java/src").rglob("*.java"), *(ROOT / "javastub").rglob("*.java")]
run("javac", "-nowarn", "--release", "11", "-classpath", ":".join(map(str, (platform_jar, *jars))),
    "-d", classes, *sources)
run("d8", "--min-api", "28", "--lib", platform_jar, "--output", dex, *jars, *classes.rglob("*.class"))
run("aapt2", "compile", "--dir", OUT / "res", "-o", OUT / "res.zip")
apk = OUT / "OpenToonz.apk"
qtapk.assemble(run, OUT, apk, manifest, platform_jar, dex, native, assets, (OUT / "res.zip",))
print(apk, apk.stat().st_size >> 20, "MB", "qt_libs:", qt_libs)
