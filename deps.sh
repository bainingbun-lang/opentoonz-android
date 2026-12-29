#!/data/data/com.termux/files/usr/bin/bash
set -e
ROOT=$HOME/fca-deps/opentoonz
P=$ROOT/prefix
B=$ROOT/build
S=$ROOT/src/thirdparty
SYS=$HOME/fca-deps/ndk/sysroot
T="--target=aarch64-linux-android28 --sysroot=$SYS"
CC="clang $T"
UNWIND=$(echo $SYS/../lib/clang/*/lib/linux/aarch64/libunwind.a)
J=3
mkdir -p $B $P/{lib/pkgconfig,include}

step() { [ -e $B/$1.ok ] && return 1; echo "== $1"; return 0; }
ok() { touch $B/$1.ok; }
if step recipes; then
python3 $ROOT/env.py png freetype libusb opengl
for d in $HOME/fca-deps/source-deps/{png-v1.6.59,freetype-VER-2-15-0,libusb-v1.0.30,opengl-v1.1.6}/prefix; do cp -r $d/include/. $P/include/; cp -r $d/lib/. $P/lib/; done
ok recipes; fi
sed -i 's/const GLchar\* \*string/const GLchar *const*string/' $P/include/GL/glext.h; cp $ROOT/stubs/include/GL/*.h $P/include/GL/
get() { [ -d $B/$1 ] || git -c advice.detachedHead=false clone -q --depth 1 --branch $3 $2 $B/$1; }
tar_get() { [ -d $B/$1 ] && return; mkdir -p $B/$1.tmp; curl -sfL $2 | tar -xz -C $B/$1.tmp; mv $B/$1.tmp/* $B/$1; rmdir $B/$1.tmp; }
cm() { cmake -S $1 -B $1/fca -G Ninja -DCMAKE_TOOLCHAIN_FILE=$ROOT/android.toolchain.cmake -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$P -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_POSITION_INDEPENDENT_CODE=ON "${@:2}" >$1.log && cmake --build $1/fca -j $J >>$1.log && cmake --install $1/fca >>$1.log; }

if step lz4; then get lz4 https://github.com/lz4/lz4 v1.10.0; cd $B/lz4/lib
  for f in *.c; do $CC -O3 -fPIC -c $f; done; llvm-ar rcs $P/lib/liblz4.a *.o; cp lz4*.h $P/include/; ok lz4; fi
if step lzo; then tar_get lzo https://www.oberhumer.com/opensource/lzo/download/lzo-2.10.tar.gz; cm $B/lzo; ok lzo; fi
if step turbojpeg; then get jpeg https://github.com/libjpeg-turbo/libjpeg-turbo 3.1.3; cm $B/jpeg -DENABLE_SHARED=OFF; ok turbojpeg; fi
if step openblas; then get openblas https://github.com/OpenMathLib/OpenBLAS v0.3.30
  M="TARGET=ARMV8 NOFORTRAN=1 NO_LAPACK=1 NO_SHARED=1 USE_THREAD=0 USE_LOCKING=1 HOSTCC=clang OSNAME=Android BINARY=64"
  make -C $B/openblas -j $J $M CC="$CC" AR=llvm-ar RANLIB=llvm-ranlib libs >$B/openblas.log 2>&1
  make -C $B/openblas $M CC="$CC" AR=llvm-ar RANLIB=llvm-ranlib PREFIX=$P install >>$B/openblas.log 2>&1; ok openblas; fi
if step superlu; then get superlu https://github.com/xiaoyeli/superlu v5.3.0
  cm $B/superlu -DXSDK_ENABLE_Fortran=OFF -Denable_internal_blaslib=OFF -DTPL_BLAS_LIBRARIES=$P/lib/libopenblas.a -Denable_tests=OFF -Denable_examples=OFF -DBUILD_SHARED_LIBS=OFF; ok superlu; fi
if step tiff; then rm -rf $B/tiff; cp -r $S/tiff-4.0.3 $B/tiff; cd $B/tiff; find . -type f -exec sed -i 's/\r$//' {} + 
  touch aclocal.m4 configure libtiff/*.in Makefile.in */Makefile.in
  CC="$CC" CFLAGS="-O2 -fPIC -I$P/include" LDFLAGS="-L$P/lib $UNWIND --unwindlib=none" bash ./configure --build=aarch64-unknown-linux-gnu --host=aarch64-unknown-linux-gnu --disable-shared --disable-cxx --disable-jbig --disable-lzma --with-jpeg-include-dir=$P/include --with-jpeg-lib-dir=$P/lib >$B/tiff.log
  make -C port -j $J >>$B/tiff.log
  make -C libtiff -j $J install prefix=$P libdir=$P/lib includedir=$P/include >>$B/tiff.log
  cp libtiff/{tiffiop.h,tif_dir.h,tif_config.h,tiffconf.h} $P/include/; ok tiff; fi
if step glu; then get glu https://gitlab.freedesktop.org/mesa/glu.git glu-9.0.3; cd $B/glu; rm -f *.o
  for f in src/libutil/*.c src/libtess/*.c; do $CC -O2 -fPIC -Iinclude -Isrc/include -I$P/include -DLIBRARYBUILD -include limits.h -c $f -o $(basename ${f%.c}).o; done
  llvm-ar rcs $P/lib/libGLU.a *.o; cp include/GL/glu.h $P/include/GL/; ok glu; fi
if step stubs; then
  cp $ROOT/stubs/include/GL/*.h $P/include/GL/
  cd $ROOT/stubs; for n in GLEW glut; do $CC -O2 -fPIC -I$P/include -c $n.c -o $n.o; llvm-ar rcs $P/lib/lib$n.a $n.o; done; ok stubs; fi
if step jsonc; then get jsonc https://github.com/json-c/json-c json-c-0.18-20240915; cm $B/jsonc -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DBUILD_APPS=OFF; ok jsonc; fi
if step mypaint; then mkdir -p $B/mypaint; curl -sfL https://github.com/mypaint/libmypaint/releases/download/v1.6.1/libmypaint-1.6.1.tar.xz | tar -xJ -C $B/mypaint --strip-components=1
  cd $B/mypaint; : > config.h
  for f in brushmodes fifo helpers mypaint-brush mypaint-brush-settings mypaint-fixed-tiled-surface mypaint-mapping mypaint-rectangle mypaint-surface mypaint-tiled-surface mypaint mypaint-symmetry mypaint-matrix operationqueue rng-double tilemap; do
    [ -f $f.c ] || continue; $CC -O3 -fPIC -I. -I$P/include -I$P/include/json-c -c $f.c -o $f.o; done
  llvm-ar rcs $P/lib/libmypaint.a *.o; mkdir -p $P/include/libmypaint; cp *.h $P/include/libmypaint/; ok mypaint; fi
if step opencv; then mkdir -p $B/opencv; curl -sfL -o $B/opencv.zip https://github.com/opencv/opencv/releases/download/4.10.0/opencv-4.10.0-android-sdk.zip
  unzip -qo $B/opencv.zip 'OpenCV-android-sdk/sdk/native/jni/*' 'OpenCV-android-sdk/sdk/native/staticlibs/arm64-v8a/*' 'OpenCV-android-sdk/sdk/native/3rdparty/libs/arm64-v8a/*' 'OpenCV-android-sdk/sdk/native/libs/arm64-v8a/*' -d $B/opencv; rm $B/opencv.zip; ok opencv; fi

ln -sfn $PREFIX/include/boost $P/include/boost
pc() { printf 'prefix=%s\nlibdir=${prefix}/lib\nincludedir=${prefix}/include\nName: %s\nDescription: %s\nVersion: %s\nLibs: -L${libdir} %s\nCflags: -I${includedir} %s\n' $P $1 $1 $2 "$3" "$4" > $P/lib/pkgconfig/$1.pc; }
pc liblz4 1.10.0 -llz4 ""
pc libusb-1.0 1.0.30 -lusb-1.0 '-I${includedir}/libusb-1.0'
pc freetype2 26.2.20 '-lfreetype -lz' '-I${includedir}/freetype2'
pc glew 2.2.0 '-lGLEW -lGL' ""
pc libmypaint 1.6.1 '-lmypaint -ljson-c -lm' '-I${includedir}/libmypaint -I${includedir}/json-c'
for f in moc rcc uic lrelease lupdate; do [ -e $PREFIX/bin/$f ] && ln -sfn $PREFIX/bin/$f $ROOT/qt/5.15.2/android/bin/$f; done
echo DEPS-LISTAS
# one gl4es instance for every OpenToonz library, with the GLEW stand-in inside
# the FCA recipe hides every symbol (right for static linking), so build one that exports them
if [ ! -e $ROOT/gl4es/lib/libGL.a ]; then
  if [ ! -d $ROOT/gl4es ]; then cp -r $HOME/fca-deps/source-deps/opengl-v1.1.6/src $ROOT/gl4es; rm -rf $ROOT/gl4es/{fca-build,lib}; patch -d $ROOT/gl4es -p1 < $ROOT/glue/gl4es.patch; fi
  sed -i 's/-fvisibility=hidden/-fvisibility=default/' $ROOT/gl4es/CMakeLists.txt
  CC="clang --target=aarch64-linux-android28 --sysroot=$SYS" cmake -S $ROOT/gl4es -B $ROOT/gl4es/fca-build -DCMAKE_BUILD_TYPE=Release -DANDROID=ON -DNOX11=ON -DNOEGL=ON -DSTATICLIB=ON -DNO_INIT_CONSTRUCTOR=ON -DDEFAULT_ES=2 -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_TRY_COMPILE_TARGET_TYPE=STATIC_LIBRARY
  cmake --build $ROOT/gl4es/fca-build -j 3
fi
clang++ --target=aarch64-linux-android28 --sysroot=$SYS -shared -Wl,-Bsymbolic -o $P/lib/libgl4es.so -Wl,-soname,libgl4es.so \
  -Wl,--whole-archive $ROOT/gl4es/lib/libGL.a $P/lib/libGLEW.a -Wl,--no-whole-archive --unwindlib=none $UNWIND -lGLESv2 -lEGL -llog -ldl -lm
$CC -O2 -fPIC -shared $ROOT/glue/ctxhook.c -o $P/lib/libctxhook.so -Wl,-soname,libctxhook.so --unwindlib=none $UNWIND -L$P/lib -lgl4es -lEGL -ldl
echo GL4ES-COMPARTIDA
