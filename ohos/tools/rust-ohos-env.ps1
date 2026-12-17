# 依据: rustc book "aarch64-unknown-linux-ohos" (Tier 2, rustup target add); OpenHarmony native sysroot. 仅进程内设置。用法: . .\tools\rust-ohos-env.ps1
$r = Split-Path $PSScriptRoot
$env:RUSTUP_HOME = "$r\.toolchain\rustup"; $env:CARGO_HOME = "$r\.toolchain\cargo"
$env:Path = "$r\.toolchain\cargo\bin;" + $env:Path
$cc = "$r\tools\ohos-cc"
$env:CC_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-clang.cmd"
$env:CXX_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-clang++.cmd"
$env:AR_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-ar.cmd"
$env:CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER = "$cc\aarch64-ohos-clang.cmd"
# x86_64-unknown-linux-ohos (Tier 2, same rustc book page) for the x86 emulator on Windows: native code must be
# built as x86_64 there (「设备支持类型」: 使用x86模拟器时 … 需要编译出x86_64版本的so, API 26.0.0).
$env:CC_x86_64_unknown_linux_ohos = "$cc\x86_64-ohos-clang.cmd"
$env:CXX_x86_64_unknown_linux_ohos = "$cc\x86_64-ohos-clang++.cmd"
$env:AR_x86_64_unknown_linux_ohos = "$cc\x86_64-ohos-ar.cmd"
$env:CARGO_TARGET_X86_64_UNKNOWN_LINUX_OHOS_LINKER = "$cc\x86_64-ohos-clang.cmd"
$env:HTTPS_PROXY = 'http://127.0.0.1:10808'
