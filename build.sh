#!/data/data/com.termux/files/usr/bin/bash
# compile what changed and package apk/OpenToonz.apk
cd ~/fca-deps/opentoonz || exit 1
ninja -C obj -j 3 bin/OpenToonz > build.log 2>&1 || { grep 'error:' build.log | head -5; exit 1; }
python package.py
