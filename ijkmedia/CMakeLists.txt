cmake_minimum_required(VERSION 3.18)
project(ijkplayer LANGUAGES C CXX)

option(IJK_ENABLE_PROFILER "Enable android-ndk-profiler" OFF)

# Global compiler & linker flags matching legacy Application.mk + 16KB page alignment
add_compile_options(-Wall -pipe -fstrict-aliasing -Wno-psabi)
add_link_options(-Wl,-z,max-page-size=16384)

# Resolve prebuilt FFmpeg output directory for the target ABI
if(NOT FFMPEG_OUTPUT_PATH)
    if(ANDROID_ABI STREQUAL "armeabi-v7a")
        set(_FFMPEG_ARCH_DIR "ffmpeg-armv7a")
    elseif(ANDROID_ABI STREQUAL "arm64-v8a")
        set(_FFMPEG_ARCH_DIR "ffmpeg-arm64")
    elseif(ANDROID_ABI STREQUAL "x86")
        set(_FFMPEG_ARCH_DIR "ffmpeg-x86")
    elseif(ANDROID_ABI STREQUAL "x86_64")
        set(_FFMPEG_ARCH_DIR "ffmpeg-x86_64")
    else()
        message(FATAL_ERROR "Unsupported ANDROID_ABI: ${ANDROID_ABI}")
    endif()
    set(FFMPEG_OUTPUT_PATH "${CMAKE_CURRENT_SOURCE_DIR}/../android/contrib/build/${_FFMPEG_ARCH_DIR}/output")
endif()

set(FFMPEG_INCLUDE_PATH "${FFMPEG_OUTPUT_PATH}/include")
set(FFMPEG_SHARED_LIB "${FFMPEG_OUTPUT_PATH}/libijkffmpeg.so")

if(NOT EXISTS "${FFMPEG_SHARED_LIB}")
    message(FATAL_ERROR "libijkffmpeg.so not found at ${FFMPEG_SHARED_LIB}. Run android/contrib/compile-ffmpeg.sh first.")
endif()

add_library(ijkffmpeg SHARED IMPORTED GLOBAL)
set_target_properties(ijkffmpeg PROPERTIES
    IMPORTED_LOCATION "${FFMPEG_SHARED_LIB}"
    INTERFACE_INCLUDE_DIRECTORIES "${FFMPEG_INCLUDE_PATH}"
)

# android-ndk-profiler (real or dummy)
set(_IJKPROF_REAL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../ijkprof/android-ndk-profiler/jni")
set(_IJKPROF_DUMMY_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../ijkprof/android-ndk-profiler-dummy/jni")
if(IJK_ENABLE_PROFILER AND EXISTS "${_IJKPROF_REAL_DIR}/prof.c")
    set(_IJKPROF_DIR "${_IJKPROF_REAL_DIR}")
else()
    set(_IJKPROF_DIR "${_IJKPROF_DUMMY_DIR}")
endif()

add_library(android-ndk-profiler STATIC
    "${_IJKPROF_DIR}/prof.c"
)
target_include_directories(android-ndk-profiler PUBLIC "${_IJKPROF_DIR}")
target_link_libraries(android-ndk-profiler PRIVATE log)

# yuv_static (external sub-repo ijkmedia/ijkyuv)
set(IJKYUV_SOURCES
    ijkyuv/source/compare.cc
    ijkyuv/source/compare_common.cc
    ijkyuv/source/compare_posix.cc
    ijkyuv/source/convert.cc
    ijkyuv/source/convert_argb.cc
    ijkyuv/source/convert_from.cc
    ijkyuv/source/convert_from_argb.cc
    ijkyuv/source/convert_to_argb.cc
    ijkyuv/source/convert_to_i420.cc
    ijkyuv/source/cpu_id.cc
    ijkyuv/source/format_conversion.cc
    ijkyuv/source/planar_functions.cc
    ijkyuv/source/rotate.cc
    ijkyuv/source/rotate_argb.cc
    ijkyuv/source/rotate_mips.cc
    ijkyuv/source/row_any.cc
    ijkyuv/source/row_common.cc
    ijkyuv/source/row_mips.cc
    ijkyuv/source/row_posix.cc
    ijkyuv/source/scale.cc
    ijkyuv/source/scale_argb.cc
    ijkyuv/source/scale_common.cc
    ijkyuv/source/scale_mips.cc
    ijkyuv/source/scale_posix.cc
    ijkyuv/source/video_common.cc
)

if(ANDROID_ABI STREQUAL "armeabi-v7a")
    set(IJKYUV_NEON_SOURCES
        ijkyuv/source/compare_neon.cc
        ijkyuv/source/rotate_neon.cc
        ijkyuv/source/row_neon.cc
        ijkyuv/source/scale_neon.cc
    )
    set_source_files_properties(${IJKYUV_NEON_SOURCES} PROPERTIES COMPILE_OPTIONS "-mfpu=neon")
    list(APPEND IJKYUV_SOURCES ${IJKYUV_NEON_SOURCES})
elseif(ANDROID_ABI STREQUAL "arm64-v8a")
    list(APPEND IJKYUV_SOURCES
        ijkyuv/source/compare_neon64.cc
        ijkyuv/source/rotate_neon64.cc
        ijkyuv/source/row_neon64.cc
        ijkyuv/source/scale_neon64.cc
    )
endif()

add_library(yuv_static STATIC ${IJKYUV_SOURCES})
target_include_directories(yuv_static PUBLIC "${CMAKE_CURRENT_SOURCE_DIR}/ijkyuv/include")
if(ANDROID_ABI STREQUAL "armeabi-v7a" OR ANDROID_ABI STREQUAL "arm64-v8a")
    target_compile_definitions(yuv_static PRIVATE LIBYUV_NEON)
endif()

# ijksoundtouch (external sub-repo ijkmedia/ijksoundtouch)
add_library(ijksoundtouch STATIC
    ijksoundtouch/source/SoundTouch/AAFilter.cpp
    ijksoundtouch/source/SoundTouch/FIFOSampleBuffer.cpp
    ijksoundtouch/source/SoundTouch/FIRFilter.cpp
    ijksoundtouch/source/SoundTouch/cpu_detect_x86.cpp
    ijksoundtouch/source/SoundTouch/sse_optimized.cpp
    ijksoundtouch/source/SoundTouch/RateTransposer.cpp
    ijksoundtouch/source/SoundTouch/InterpolateCubic.cpp
    ijksoundtouch/source/SoundTouch/InterpolateLinear.cpp
    ijksoundtouch/source/SoundTouch/InterpolateShannon.cpp
    ijksoundtouch/source/SoundTouch/TDStretch.cpp
    ijksoundtouch/source/SoundTouch/BPMDetect.cpp
    ijksoundtouch/source/SoundTouch/PeakFinder.cpp
    ijksoundtouch/source/SoundTouch/SoundTouch.cpp
    ijksoundtouch/source/SoundTouch/mmx_optimized.cpp
    ijksoundtouch/ijksoundtouch_wrap.cpp
)
target_include_directories(ijksoundtouch
    PUBLIC  "${CMAKE_CURRENT_SOURCE_DIR}/ijksoundtouch/include"
    PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/ijksoundtouch"
            "${CMAKE_CURRENT_SOURCE_DIR}"
)

add_subdirectory(ijkj4a)
add_subdirectory(ijksdl)
add_subdirectory(ijkplayer)
