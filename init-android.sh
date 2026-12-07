#! /usr/bin/env bash
#
# Copyright (C) 2013-2015 Bilibili
# Copyright (C) 2013-2015 Zhang Rui <bbcallen@gmail.com>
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

IJK_FFMPEG_UPSTREAM=https://github.com/FFmpeg/FFmpeg.git
IJK_FFMPEG_FORK=https://github.com/FFmpeg/FFmpeg.git
IJK_FFMPEG_COMMIT=n6.1.7
IJK_FFMPEG_LOCAL_REPO=extra/ffmpeg
IJK_FFMPEG_PATCH_DIR="$(pwd)/android/contrib/patches/ffmpeg-n6.1"

if [ "$IJK_FFMPEG_REPO_URL" != "" ]; then
    IJK_FFMPEG_UPSTREAM=$IJK_FFMPEG_REPO_URL
    IJK_FFMPEG_FORK=$IJK_FFMPEG_REPO_URL
fi

set -e
TOOLS=tools

git --version

echo "== pull ffmpeg base =="
if [ ! -d "$IJK_FFMPEG_LOCAL_REPO" ]; then
    git clone --depth=1 --branch ${IJK_FFMPEG_COMMIT} $IJK_FFMPEG_UPSTREAM $IJK_FFMPEG_LOCAL_REPO
else
    if [ "$(git -C $IJK_FFMPEG_LOCAL_REPO rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
        if ! git -C $IJK_FFMPEG_LOCAL_REPO rev-parse --verify -q ${IJK_FFMPEG_COMMIT}^{commit} >/dev/null 2>&1; then
            git -C $IJK_FFMPEG_LOCAL_REPO fetch --depth=1 origin tag ${IJK_FFMPEG_COMMIT}
        fi
    else
        sh $TOOLS/pull-repo-base.sh $IJK_FFMPEG_UPSTREAM $IJK_FFMPEG_LOCAL_REPO
    fi
fi

function pull_fork()
{
    echo "== pull ffmpeg fork $1 =="
    local TARGET_DIR="android/contrib/ffmpeg-$1"
    if [ ! -d "$TARGET_DIR" ]; then
        if [ "$(git -C $IJK_FFMPEG_LOCAL_REPO rev-parse --is-shallow-repository 2>/dev/null)" = "true" ]; then
            git clone --no-hardlinks ${IJK_FFMPEG_LOCAL_REPO} "$TARGET_DIR"
        else
            sh $TOOLS/pull-repo-ref.sh $IJK_FFMPEG_FORK "$TARGET_DIR" ${IJK_FFMPEG_LOCAL_REPO}
        fi
    fi
    cd "$TARGET_DIR"
    git checkout -B ijkplayer ${IJK_FFMPEG_COMMIT}
    git reset --hard ${IJK_FFMPEG_COMMIT}
    git clean -fdx
    if [ -d "$IJK_FFMPEG_PATCH_DIR" ]; then
        for PATCH_FILE in "$IJK_FFMPEG_PATCH_DIR"/*.patch; do
            if [ -f "$PATCH_FILE" ]; then
                echo "apply $(basename "$PATCH_FILE")"
                git apply "$PATCH_FILE"
            fi
        done
    fi
    cd -
}

pull_fork "armv7a"
pull_fork "arm64"
pull_fork "x86"
pull_fork "x86_64"

./init-config.sh
./init-android-libyuv.sh
./init-android-soundtouch.sh
