#!/data/data/com.termux/files/usr/bin/bash
# OpenToonz source (patched) and Qt 5.15.2 for Android
set -e
cd "$(dirname "$0")"
if [ ! -d src ]; then
  rm -rf src.tmp
  git init -q src.tmp
  export GIT_LFS_SKIP_SMUDGE=1
  git -C src.tmp fetch -q --depth 1 https://github.com/opentoonz/opentoonz 376c65e9994f3dcc5792e60306c773d391ffe76a
  git -C src.tmp checkout -q FETCH_HEAD
  git -C src.tmp apply ../opentoonz-android.patch
  mv src.tmp src
fi
BASE=https://download.qt.io/online/qtsdkrepository/linux_x64/android/qt5_5152
mkdir -p dl qt
get() {
  [ -f dl/$2.7z ] || { curl -fL -o dl/$2.part $BASE/$1/5.15.2-0-202011130628$2-Linux-RHEL_7_6-Clang-Android-Android_ANY-Multi.7z && mv dl/$2.part dl/$2.7z; }
  7z x -y -oqt dl/$2.7z >/dev/null
}
for a in qtbase qtmultimedia qtsvg qttools qtserialport; do get qt.qt5.5152.android $a; done
get qt.qt5.5152.qtscript.android qtscript
