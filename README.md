# OpenToonz on Android (unofficial)

[OpenToonz](https://github.com/opentoonz/opentoonz) 2D animation software built as an ARM64 APK, compiled on the phone itself in Termux with [FCA](https://github.com/bainingbun-lang/Fullcode-Alchemist-V3).

Not affiliated with or endorsed by the OpenToonz team. **Work in progress**, tested on a single phone.

![Drawing in OpenToonz on a phone](docs/drawing.png)

## Status

Works on the test phone: starting, menus, drawing with the brush, undo, saving a scene, reopening it, scene thumbnails, listing the phone's folders in the file browser.

Not tested: saving or opening scenes in the phone's storage, vector levels, fill, playback, stylus pressure, tablets, any other device.

Does not work or is missing:

- No video export (FFmpeg is not included).
- Text drawn inside the viewer with GLUT does not appear.
- English only (translations are not built).
- It is the desktop interface scaled to fit: buttons are small on a phone.

On first start the app asks for "All files access", so it can open and save your projects anywhere on the phone. You can refuse.

## What the port changes

- `opentoonz-android.patch`: changes to OpenToonz at commit `376c65e9994f3dcc5792e60306c773d391ffe76a`.
- `glue/`: OpenToonz needs desktop OpenGL, provided by [gl4es](https://github.com/ptitSeb/gl4es). `ctxhook.c` keeps gl4es in step with the contexts and framebuffers Qt switches; `gl4es.patch` fixes shared contexts and blending.
- `javastub/`: the Android activity (interface scale, file permission).
- `stubs/`: minimal GLEW and GLUT stand-ins.

## Build

These scripts are the ones used for the port, but **the whole sequence has not been run from a clean install**. Expect to fix something, and please report it.

1. Termux packages (`qt5-*` come from `x11-repo`):

   ```sh
   pkg install x11-repo
   pkg install clang llvm cmake ninja make git curl unzip 7zip patch perl pkg-config python patchelf boost boost-headers openjdk-17 aapt aapt2 d8 apksigner qt5-qtbase-cross-tools qt5-qttools-cross-tools
   ```

2. In `~/fca-deps` you need, as for FCA:
   - `ndk/sysroot` and `ndk/lib/clang/*/lib/linux/aarch64/libunwind.a` from the Android NDK (r26d was used),
   - `android.jar`,
   - a signing key:

     ```sh
     mkdir -p ~/fca-deps/apk
     keytool -genkeypair -keystore ~/fca-deps/apk/debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
     ```

3. The scripts expect these exact folders:

   ```sh
   git clone https://github.com/bainingbun-lang/Fullcode-Alchemist-V3 ~/fca-v3
   git clone https://github.com/bainingbun-lang/opentoonz-android ~/fca-deps/opentoonz
   cd ~/fca-deps/opentoonz
   ./fetch.sh && ./deps.sh && ./configure.sh && ./build.sh
   ```

The APK ends up in `apk/OpenToonz.apk`. Android may kill Termux if you raise the number of parallel jobs.

## License

OpenToonz is under the BSD 3-Clause license ([LICENSE.txt](LICENSE.txt)), with third-party parts under their own licenses. The patch and scripts in this repository are offered under the same BSD 3-Clause terms. `gl4es.patch` and `gl4esinit.h` come from gl4es (MIT).
