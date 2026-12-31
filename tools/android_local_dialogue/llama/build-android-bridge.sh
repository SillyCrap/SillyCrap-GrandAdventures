#!/usr/bin/env bash
set -euo pipefail
# Requires verified upstream sources at pinned commit; official NDK r27d; Android API 26+
# SDK android.jar, Gradle/JDK 17 and Godot 4.8 build tools. Nothing is downloaded by this script.
: "${LLAMA_SRC:?Point to pinned official llama.cpp source}"
: "${ANDROID_NDK:?Point to Android NDK r27d root}"
: "${ANDROID_JAR:?Point to Android platform android.jar}"
: "${GODOT_JAR:?Point to actual Godot 4.8.0.stable AAR classes.jar}"
: "${JAVAC:=javac}"
: "${JAR:=jar}"
root="$(cd "$(dirname "$0")" && pwd)"
cd "$root"
cmake -S src/main/cpp -B build-arm64 -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-26 -DANDROID_STL=c++_static \
  -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON -DCMAKE_BUILD_TYPE=Release \
  -DLLAMA_SRC="$LLAMA_SRC"
cmake --build build-arm64 --target child_local_ai -j"${BUILD_JOBS:-2}"
mkdir -p artifact/aar/jni/arm64-v8a artifact/classes
"$JAVAC" -source 17 -target 17 -cp "$ANDROID_JAR:$GODOT_JAR" \
 -d artifact/classes src/main/java/com/sillycrap/childai/ChildLocalAIPlugin.java
"$JAR" cf artifact/aar/classes.jar -C artifact/classes .
cp src/main/AndroidManifest.xml artifact/aar/
cp build-arm64/libchild_local_ai.so artifact/aar/jni/arm64-v8a/
"$ANDROID_NDK/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-strip" --strip-unneeded artifact/aar/jni/arm64-v8a/libchild_local_ai.so
printf '%s\n' '-keep class com.sillycrap.childai.ChildLocalAIPlugin { public *; private native <methods>; }' > artifact/aar/proguard.txt
touch artifact/aar/R.txt
mkdir -p artifact/aar/META-INF
cp LLAMA_CPP_LICENSE.txt artifact/aar/META-INF/LICENSE_llama_cpp.txt
(cd artifact/aar && zip -Xq -r "$root/addons/child_local_ai/child-local-ai.aar" .)
