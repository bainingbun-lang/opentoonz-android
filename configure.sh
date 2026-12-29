#!/data/data/com.termux/files/usr/bin/bash
ROOT=$HOME/fca-deps/opentoonz
P=$ROOT/prefix
QT=$ROOT/qt/5.15.2/android
T=$ROOT/src/thirdparty/tiff-4.0.3/libtiff
mkdir -p $T/.libs && cp $P/lib/libtiff.a $T/.libs/ && cp $P/include/{tif_config.h,tiffconf.h} $T/
python3 $ROOT/env.py
sed -i "s|set(FCA_PREFIXES \"$P\")|set(FCA_PREFIXES \"$P;$QT\")|" $ROOT/android.toolchain.cmake
PKG_CONFIG_PATH= cmake -S $ROOT/src/toonz/sources -B $ROOT/obj -G Ninja -DCMAKE_TOOLCHAIN_FILE=$ROOT/android.toolchain.cmake \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_PREFIX_PATH="$P;$QT" \
  -DGL_LIB=$P/lib/libgl4es.so -DOpenCV_DIR=$ROOT/build/opencv/OpenCV-android-sdk/sdk/native/jni -DWITH_TRANSLATION=OFF -DANDROID_NDK_ABI_NAME=arm64-v8a \
  -DBoost_INCLUDE_DIR=$P/include -DSuperLU_INCLUDE_DIR=$P/include -DSuperLU_LIBRARY=$P/lib/libsuperlu.a \
  -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DPTHREAD_LIBRARY=$HOME/fca-deps/ndk/sysroot/usr/lib/aarch64-linux-android/28/libc.so
