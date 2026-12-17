# V-19: build richerfu/tauri-demo (Tauri OHOS fork) on Windows. Log: .toolchain/v19-build.log
# Steps follow the demo README (pnpm install; OHOS_HOME = SDK dir with ets/js/native/toolchains;
# cargo tauri ohos build). Caches stay in .toolchain/ (pnpm store, cargo home).
# compatibleSdkVersion/targetSdkVersion "26.0.0": AGENTS.md baseline (HarmonyOS 7 = API 26.0.0, docs/PLAN.md §4).
# -Target: aarch64 for devices, x86_64 for the Windows x86 emulator (「设备支持类型」: x86 模拟器要 x86_64 的 so, API 26.0.0).
param([switch]$SkipPnpm, [string[]]$Target = @('aarch64'))
$root = Split-Path $PSScriptRoot
$demo = "$root\probes\v19-tauri-ohos"
$log = "$root\.toolchain\v19-build.log"
. "$PSScriptRoot\rust-ohos-env.ps1"
. "$PSScriptRoot\env.ps1"
$env:OHOS_HOME = 'C:\Users\yxxck\HarmonyOS\command-line-tools\sdk\default\openharmony'
$env:npm_config_proxy = $env:HTTPS_PROXY; $env:npm_config_https_proxy = $env:HTTPS_PROXY
$env:XDG_CACHE_HOME = "$root\.toolchain\xdg-cache"; $env:XDG_STATE_HOME = "$root\.toolchain\xdg-state"; $env:XDG_DATA_HOME = "$root\.toolchain\xdg-data"
$env:CI = 'true'
# pnpm 11: every pnpm call (incl. tauri's beforeBuildCommand) must use the same store; esbuild's
# postinstall only re-checks its binary (the @esbuild/win32-x64 package ships it), so don't fail on it.
$env:npm_config_store_dir = "$root\.toolchain\pnpm-store"; $env:npm_config_strict_dep_builds = 'false'
"start $(Get-Date -Format o) OHOS_HOME=$env:OHOS_HOME" | Set-Content $log -Encoding utf8
if (-not $SkipPnpm) {
  Push-Location $demo
  pnpm install --store-dir "$root\.toolchain\pnpm-store" *>> $log
  "pnpm install exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
  Pop-Location
}
Push-Location "$demo\src-tauri"
$cfg = '{"build":{"beforeBuildCommand":"pnpm --dir ' + ($demo -replace '\\','/') + ' build"}}'
cargo tauri ohos build --ci --target @Target --config $cfg *>> $log
"tauri ohos build exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
Pop-Location
# tauri-cli spawns `ohpm` without the .bat suffix, so on Windows HAP assembly fails with os error 2
# after the Rust build; the demo README's fallback is to run ohpm + hvigor directly.
# -p buildMode=release: cloud debug accepts release-signed packages only (agc-clouddebug-faq, MCP C12).
Push-Location "$demo\src-tauri\gen\ohos"
ohpm install *>> $log
hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default -p buildMode=release --no-daemon *>> $log
"hvigor exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
Pop-Location
Get-ChildItem "$demo\src-tauri\gen\ohos" -Recurse -Filter *.hap -ErrorAction SilentlyContinue |
  ForEach-Object { "HAP $($_.FullName) $($_.Length)" } | Add-Content $log
"end $(Get-Date -Format o)" | Add-Content $log
