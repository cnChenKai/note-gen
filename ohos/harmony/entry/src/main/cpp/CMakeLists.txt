# libentry.so = C++ N-API shell (napi_init.cpp) + Rust core staticlib (core/, crate notegen-core).
# Same link recipe as V-03 (probes/v03-napi), which loaded and ran on a real device.
# 依据（huawei-dev-knowledge MCP，API 26.0.0）：
#  - 「使用DevEco Studio模板构建NDK工程」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-ide
#  - 「在NDK工程中使用预构建库」(IMPORTED 库、SONAME 要求) https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-prebuilts
#  - 「使用Node-API实现跨语言交互开发流程」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process
# libentry.so is produced by CMake, so it gets a SONAME (build-with-ndk-prebuilts).
cmake_minimum_required(VERSION 3.5.0)
project(JotBrewEntry)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(${NATIVERENDER_ROOT_PATH})

# Rust staticlib, copied here per ABI by tools/build-app.ps1 (cargo build --target <triple>-unknown-linux-ohos).
add_library(ngcore STATIC IMPORTED)
set_target_properties(ngcore PROPERTIES
    IMPORTED_LOCATION ${NATIVERENDER_ROOT_PATH}/libs/${OHOS_ARCH}/libnotegen_core.a)

add_library(entry SHARED napi_init.cpp)
# `unwind` and `c`: `rustc --print native-static-libs` for these targets reports `-lunwind -lc`.
target_link_libraries(entry PUBLIC libace_napi.z.so ngcore unwind)
# Drop Rust code the shell never reaches and keep Rust symbols out of the export table (V-03: 12.9 MB -> 9.7 MB).
target_link_options(entry PRIVATE "-Wl,--gc-sections" "-Wl,--exclude-libs,ALL")
