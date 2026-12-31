#!/usr/bin/env bash
set -euo pipefail
# Supply local, already obtained NDK, CMake, Ninja and exact eSpeak source.
# No network downloads by this build script.
: "${ANDROID_NDK_HOME:?set installed Android NDK r27d path}"
: "${ESPEAK_SOURCE:?set extracted eSpeak-ng 1.52.0 source path}"
b=build-espeak-arm64
cmake -S "$ESPEAK_SOURCE" -B "$b" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-26 -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DUSE_MBROLA=OFF -DUSE_LIBSONIC=OFF \
  -DUSE_LIBPCAUDIO=OFF -DUSE_ASYNC=OFF -DUSE_KLATT=OFF -DUSE_SPEECHPLAYER=OFF \
  -DSONIC_LIB=unused -DSONIC_INC=unused
cmake --build "$b" --target espeak-ng -j2
mkdir -p jni/arm64-v8a
"$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang" \
  -shared -fPIC -O2 -Wl,-z,relro,-z,now -Wl,-z,max-page-size=16384 \
  -I "$ESPEAK_SOURCE/src/include" src/main/cpp/child_voice_g2p.c \
  "$b/src/libespeak-ng/libespeak-ng.a" "$b/src/ucd-tools/libucd.a" -lm \
  -o jni/arm64-v8a/libchildvoice_g2p.so
