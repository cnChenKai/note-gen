# V-19: does NoteGen's own Rust backend (upstream src-tauri, copied to probes/v19-notegen, only the
# tauri crates patched to the tauri-apps feat/open-harmony fork) type-check for aarch64-unknown-linux-ohos?
# --keep-going collects every failing crate in one pass. Log: .toolchain/v19-notegen-check.log
$root = Split-Path $PSScriptRoot
$log = "$root\.toolchain\v19-notegen-check.log"
. "$PSScriptRoot\rust-ohos-env.ps1"
$sdk = 'C:\Users\yxxck\HarmonyOS\command-line-tools\sdk\default\openharmony'
$env:OHOS_HOME = $sdk; $env:OHOS_NDK_HOME = $sdk; $env:OHOS_BASE_SDK_HOME = $sdk
"start $(Get-Date -Format o)" | Set-Content $log -Encoding utf8
Push-Location "$root\probes\v19-notegen\src-tauri"
cargo check --release --target aarch64-unknown-linux-ohos --keep-going --message-format short *>> $log
"cargo check exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
Pop-Location
