# 依据: rustc book "aarch64-unknown-linux-ohos" (Tier 2, rustup target add); OpenHarmony native sysroot. 仅进程内设置。用法: . .\tools\rust-ohos-env.ps1
$r = Split-Path $PSScriptRoot
$env:RUSTUP_HOME = "$r\.toolchain\rustup"; $env:CARGO_HOME = "$r\.toolchain\cargo"
$env:Path = "$r\.toolchain\cargo\bin;" + $env:Path
$cc = "$r\tools\ohos-cc"
$env:CC_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-clang.cmd"
$env:CXX_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-clang++.cmd"
$env:AR_aarch64_unknown_linux_ohos = "$cc\aarch64-ohos-ar.cmd"
$env:CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER = "$cc\aarch64-ohos-clang.cmd"
$env:HTTPS_PROXY = 'http://127.0.0.1:10808'
