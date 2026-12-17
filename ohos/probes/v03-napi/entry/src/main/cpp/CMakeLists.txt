# V-03 probe: Rust staticlib + C++ N-API shell -> libentry.so (built by hvigor with the NDK toolchain).
# 依据（官方知识 MCP，API 26.0.0）：
#  - 「使用DevEco Studio模板构建NDK工程」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-ide
#  - 「在NDK工程中使用预构建库」(IMPORTED 库、SONAME 要求) https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-prebuilts
#  - 「使用Node-API实现跨语言交互开发流程」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
# libentry.so 由 CMake 产出，SONAME 由 CMake 自动设置（build-with-ndk-prebuilts「预构建库的SONAME问题」）。
cmake_minimum_required(VERSION 3.5.0)
project(NgV03)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(${NATIVERENDER_ROOT_PATH})

# Rust staticlib, copied here by tools/build-v03.ps1 (cargo build --target aarch64-unknown-linux-ohos).
add_library(ngcore STATIC IMPORTED)
set_target_properties(ngcore PROPERTIES
    IMPORTED_LOCATION ${NATIVERENDER_ROOT_PATH}/libs/${OHOS_ARCH}/libng_v03.a)

add_library(entry SHARED napi_init.cpp)
# `unwind` and `c`: what `rustc --print native-static-libs` reports for this target.
target_link_libraries(entry PUBLIC libace_napi.z.so ngcore unwind)
# Drop Rust code the N-API shell never reaches (rustc's own cdylib link does this by default).
target_link_options(entry PRIVATE "-Wl,--gc-sections" "-Wl,--exclude-libs,ALL")
