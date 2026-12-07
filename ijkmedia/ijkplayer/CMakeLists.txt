execute_process(
    COMMAND sh "${CMAKE_CURRENT_SOURCE_DIR}/version.sh" "${CMAKE_CURRENT_SOURCE_DIR}" "ijkversion.h"
)

add_library(ijkplayer SHARED
    ff_cmdutils.c
    ff_ffplay.c
    ff_ffpipeline.c
    ff_ffpipenode.c
    ijkmeta.c
    ijkplayer.c
    pipeline/ffpipeline_ffplay.c
    pipeline/ffpipenode_ffplay_vdec.c
    android/ffmpeg_api_jni.c
    android/ijkplayer_android.c
    android/ijkplayer_jni.c
    android/pipeline/ffpipeline_android.c
    android/pipeline/ffpipenode_android_mediacodec_vdec.c
    ijkavformat/allformats.c
    ijkavformat/cJSON.c
    ijkavformat/ijklas.c
    ijkavformat/ijklivehook.c
    ijkavformat/ijkmediadatasource.c
    ijkavformat/ijkio.c
    ijkavformat/ijkiomanager.c
    ijkavformat/ijkiocache.c
    ijkavformat/ijkioffio.c
    ijkavformat/ijkioandroidio.c
    ijkavformat/ijkioprotocol.c
    ijkavformat/ijkioapplication.c
    ijkavformat/ijkiourlhook.c
    ijkavformat/ijkasync.c
    ijkavformat/ijkurlhook.c
    ijkavformat/ijklongurl.c
    ijkavformat/ijksegment.c
    ijkavutil/ijkdict.c
    ijkavutil/ijkutils.c
    ijkavutil/ijkthreadpool.c
    ijkavutil/ijktree.c
    ijkavutil/ijkfifo.c
    ijkavutil/ijkstl.cpp
)

target_compile_options(ijkplayer PRIVATE $<$<COMPILE_LANGUAGE:C>:-std=c99>)
if(ANDROID_ABI STREQUAL "armeabi-v7a")
    target_compile_options(ijkplayer PRIVATE $<$<COMPILE_LANGUAGE:C>:-mfloat-abi=soft>)
endif()

target_include_directories(ijkplayer PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}"
    "${CMAKE_CURRENT_SOURCE_DIR}/.."
    "${CMAKE_CURRENT_SOURCE_DIR}/../ijkj4a"
    "${FFMPEG_INCLUDE_PATH}"
)

target_link_libraries(ijkplayer PRIVATE
    ijkffmpeg
    ijksdl
    android-ndk-profiler
    ijksoundtouch
    log
    android
)
