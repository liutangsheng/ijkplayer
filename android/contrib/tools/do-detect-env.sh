#! /usr/bin/env bash
#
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

# This script is based on projects below
# https://github.com/yixia/FFmpeg-Android
# http://git.videolan.org/?p=vlc-ports/android.git;a=summary

#--------------------
set -e

UNAME_S=$(uname -s)
UNAME_SM=$(uname -sm)
echo "build on $UNAME_SM"

echo "ANDROID_NDK=$ANDROID_NDK"

if [ -z "$ANDROID_NDK" ]; then
    echo "You must define ANDROID_NDK before starting."
    echo "They must point to your NDK directories."
    echo ""
    exit 1
fi

export IJK_MAKE_FLAG=
export IJK_NDK_REL=$(grep -o '^Pkg\.Revision.*=[0-9]*.*' "$ANDROID_NDK/source.properties" 2>/dev/null | sed 's/[[:space:]]*//g' | cut -d "=" -f 2)
echo "IJK_NDK_REL=$IJK_NDK_REL"

IJK_NDK_MAJOR=${IJK_NDK_REL%%.*}
if [ -z "$IJK_NDK_MAJOR" ] || [ "$IJK_NDK_MAJOR" -lt 19 ] 2>/dev/null; then
    echo "You need the NDK r19 or later (detected: ${IJK_NDK_REL:-unknown})"
    exit 1
fi

case "$UNAME_S" in
    Darwin)
        if [ -d "$ANDROID_NDK/toolchains/llvm/prebuilt/darwin-arm64/bin" ]; then
            IJK_HOST_TAG=darwin-arm64
        else
            IJK_HOST_TAG=darwin-x86_64
        fi
        export IJK_MAKE_FLAG=-j$(sysctl -n machdep.cpu.thread_count)
    ;;
    Linux)
        IJK_HOST_TAG=linux-x86_64
        export IJK_MAKE_FLAG=-j$(nproc)
    ;;
    CYGWIN_NT-*|MINGW*)
        IJK_HOST_TAG=windows-x86_64
        IJK_WIN_TEMP="$(cygpath -am /tmp)"
        export TEMPDIR=$IJK_WIN_TEMP/
        echo "Cygwin temp prefix=$IJK_WIN_TEMP/"
    ;;
    *)
        IJK_HOST_TAG=linux-x86_64
    ;;
esac

export IJK_NDK_TOOLCHAIN_BIN="$ANDROID_NDK/toolchains/llvm/prebuilt/$IJK_HOST_TAG/bin"
export IJK_NDK_SYSROOT="$ANDROID_NDK/toolchains/llvm/prebuilt/$IJK_HOST_TAG/sysroot"

if [ ! -d "$IJK_NDK_TOOLCHAIN_BIN" ]; then
    echo "Cannot find NDK LLVM toolchain at: $IJK_NDK_TOOLCHAIN_BIN"
    exit 1
fi

echo "NDKr$IJK_NDK_REL detected (LLVM toolchain: $IJK_HOST_TAG)"
