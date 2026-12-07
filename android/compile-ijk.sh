#! /usr/bin/env bash
#
# Copyright (C) 2013-2014 Bilibili
# Copyright (C) 2013-2014 Zhang Rui <bbcallen@gmail.com>
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

set -e

if [ -z "$ANDROID_NDK" ]; then
    echo "You must define ANDROID_NDK before starting."
    echo "It must point to your NDK directory."
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
IJKMEDIA_DIR="$(cd "$SCRIPT_DIR/../ijkmedia" && pwd)"

REQUEST_TARGET=$1
REQUEST_SUB_CMD=$2
ACT_ABI_32="armv7a x86"
ACT_ABI_64="armv7a arm64 x86 x86_64"
ACT_ABI_ALL=$ACT_ABI_64
UNAME_S=$(uname -s)

CPU_COUNT=4
if which nproc >/dev/null 2>&1; then
    CPU_COUNT=$(nproc)
elif [ "$UNAME_S" = "Darwin" ] && which sysctl >/dev/null 2>&1; then
    CPU_COUNT=$(sysctl -n machdep.cpu.thread_count)
fi

find_cmake() {
    if [ -n "$ANDROID_CMAKE" ] && [ -x "$ANDROID_CMAKE" ]; then
        echo "$ANDROID_CMAKE"
        return 0
    fi
    if command -v cmake >/dev/null 2>&1; then
        command -v cmake
        return 0
    fi
    for sdk_root in "$ANDROID_SDK" "$(cd "$ANDROID_NDK/../.." && pwd)"; do
        if [ -n "$sdk_root" ] && [ -d "$sdk_root/cmake" ]; then
            local found
            found=$(find "$sdk_root/cmake" -maxdepth 3 -name cmake -type f 2>/dev/null | sort -V | tail -n 1)
            if [ -n "$found" ] && [ -x "$found" ]; then
                echo "$found"
                return 0
            fi
        fi
    done
    return 1
}

CMAKE_BIN=$(find_cmake) || {
    echo "ERROR: cmake not found. Install CMake via Android SDK Manager or set ANDROID_CMAKE."
    exit 1
}

CMAKE_BIN_DIR="$(dirname "$CMAKE_BIN")"
NINJA_BIN=""
if [ -x "$CMAKE_BIN_DIR/ninja" ]; then
    NINJA_BIN="$CMAKE_BIN_DIR/ninja"
elif command -v ninja >/dev/null 2>&1; then
    NINJA_BIN="$(command -v ninja)"
fi

LLVM_STRIP=$(find "$ANDROID_NDK/toolchains/llvm/prebuilt" -maxdepth 3 -name "llvm-strip" 2>/dev/null | head -n 1)

echo "Using CMake: $CMAKE_BIN"
if [ -n "$NINJA_BIN" ]; then
    echo "Using Ninja: $NINJA_BIN"
fi

do_cmake_sub_cmd() {
    local PARAM_TARGET=$1
    local ANDROID_ABI=$2
    local SUB_CMD=$3

    local BUILD_DIR="$SCRIPT_DIR/build/cmake-$PARAM_TARGET"
    local OUTPUT_LIBS_DIR="$SCRIPT_DIR/ijkplayer/ijkplayer-$PARAM_TARGET/src/main/libs/$ANDROID_ABI"
    local FFMPEG_OUTPUT_PATH="$SCRIPT_DIR/contrib/build/ffmpeg-$PARAM_TARGET/output"
    local ENABLE_PROFILER="OFF"

    if [ "$SUB_CMD" = "prof" ] && [ "$PARAM_TARGET" = "armv7a" ]; then
        echo "profiler build: YES"
        ENABLE_PROFILER="ON"
    else
        echo "profiler build: NO"
    fi

    case "$SUB_CMD" in
        clean)
            rm -rf "$BUILD_DIR" "$OUTPUT_LIBS_DIR"
            return 0
        ;;
        rebuild)
            rm -rf "$BUILD_DIR" "$OUTPUT_LIBS_DIR"
        ;;
    esac

    if [ ! -f "$FFMPEG_OUTPUT_PATH/libijkffmpeg.so" ]; then
        echo "ERROR: $FFMPEG_OUTPUT_PATH/libijkffmpeg.so not found. Run android/contrib/compile-ffmpeg.sh $PARAM_TARGET first."
        exit 1
    fi

    local GEN_ARGS=()
    if [ -n "$NINJA_BIN" ]; then
        GEN_ARGS=(-G Ninja "-DCMAKE_MAKE_PROGRAM=$NINJA_BIN")
    fi

    "$CMAKE_BIN" \
        -S "$IJKMEDIA_DIR" \
        -B "$BUILD_DIR" \
        "${GEN_ARGS[@]}" \
        "-DCMAKE_TOOLCHAIN_FILE=$ANDROID_NDK/build/cmake/android.toolchain.cmake" \
        "-DANDROID_ABI=$ANDROID_ABI" \
        "-DANDROID_PLATFORM=android-21" \
        "-DANDROID_STL=c++_static" \
        "-DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES=ON" \
        "-DCMAKE_BUILD_TYPE=Release" \
        "-DIJK_ENABLE_PROFILER=$ENABLE_PROFILER" \
        "-DFFMPEG_OUTPUT_PATH=$FFMPEG_OUTPUT_PATH"

    "$CMAKE_BIN" --build "$BUILD_DIR" --parallel "$CPU_COUNT"

    mkdir -p "$OUTPUT_LIBS_DIR"
    cp -f "$FFMPEG_OUTPUT_PATH/libijkffmpeg.so" "$OUTPUT_LIBS_DIR/libijkffmpeg.so"
    cp -f "$BUILD_DIR/ijksdl/libijksdl.so" "$OUTPUT_LIBS_DIR/libijksdl.so"
    cp -f "$BUILD_DIR/ijkplayer/libijkplayer.so" "$OUTPUT_LIBS_DIR/libijkplayer.so"

    if [ -n "$LLVM_STRIP" ] && [ -x "$LLVM_STRIP" ]; then
        "$LLVM_STRIP" --strip-unneeded "$OUTPUT_LIBS_DIR"/*.so
    fi

    echo "Installed libraries to $OUTPUT_LIBS_DIR:"
    ls -lh "$OUTPUT_LIBS_DIR"/*.so
}

do_cmake_build() {
    local PARAM_TARGET=$1
    local PARAM_SUB_CMD=$2
    case "$PARAM_TARGET" in
        armv7a)
            do_cmake_sub_cmd armv7a armeabi-v7a "$PARAM_SUB_CMD"
        ;;
        arm64)
            do_cmake_sub_cmd arm64 arm64-v8a "$PARAM_SUB_CMD"
        ;;
        x86)
            do_cmake_sub_cmd x86 x86 "$PARAM_SUB_CMD"
        ;;
        x86_64)
            do_cmake_sub_cmd x86_64 x86_64 "$PARAM_SUB_CMD"
        ;;
        *)
            echo "Unknown arch: $PARAM_TARGET"
            exit 1
        ;;
    esac
}

case "$REQUEST_TARGET" in
    "")
        do_cmake_build armv7a
    ;;
    armv7a|arm64|x86|x86_64)
        do_cmake_build "$REQUEST_TARGET" "$REQUEST_SUB_CMD"
    ;;
    all32)
        for ABI in $ACT_ABI_32; do
            do_cmake_build "$ABI" "$REQUEST_SUB_CMD"
        done
    ;;
    all|all64)
        for ABI in $ACT_ABI_64; do
            do_cmake_build "$ABI" "$REQUEST_SUB_CMD"
        done
    ;;
    clean)
        for ABI in $ACT_ABI_ALL; do
            do_cmake_build "$ABI" clean
        done
        rm -rf "$SCRIPT_DIR/build"
    ;;
    *)
        echo "Usage:"
        echo "  compile-ijk.sh armv7a|arm64|x86|x86_64 [prof|clean|rebuild]"
        echo "  compile-ijk.sh all|all32|all64 [clean|rebuild]"
        echo "  compile-ijk.sh clean"
    ;;
esac
