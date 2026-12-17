# Build the JotBrew app HAP (harmony/): Rust core -> staticlib, frontend -> rawfile/web.zip, hvigor assembleHap.
#   .\tools\build-app.ps1 [-Abi arm64-v8a|x86_64] [-Mode release|debug] [-Diag] [-Build <n>] [-NoWeb]
#     -Abi x86_64   for the local x86 emulator (「设备支持类型」: x86 模拟器要 x86_64 的 so, API 26.0.0)
#     -Diag         diagnostics build: rawfile/diag.json (DevTools on, D panel, kill test). Never ship it.
#     -Build <n>    test upload number: versionCode + n, versionName + "-b<n>" (cloud debug refuses a second upload
#                   with the same version, docs/VERIFICATION-RESULTS.md "云调试使用经验")
#     -NoWeb        reuse the existing rawfile/web.zip
# The emulator installs the unsigned HAP; cloud devices need .\tools\sign-hap.ps1 (release profile).
# 依据: 「命令行构建应用」hvigorw assembleHap -p buildMode（ide-hmos-command-line-building-app）、「配置CPP」
#   externalNativeOptions.abiFilters（ide-hmos-hvigor-cpp）、rawfile 不压缩（packing-tool）(API 26.0.0)
param([ValidateSet('arm64-v8a', 'x86_64')][string]$Abi = 'arm64-v8a',
  [ValidateSet('debug', 'release')][string]$Mode = 'release',
  [switch]$Diag, [int]$Build = 0, [switch]$NoWeb)
$ErrorActionPreference = 'Stop'
$env:GIT_PAGER = 'cat'; $env:PAGER = 'cat'
$root = Split-Path $PSScriptRoot
$app = "$root\harmony"
$entry = "$app\entry"
$raw = "$entry\src\main\resources\rawfile"
$triple = @{ 'arm64-v8a' = 'aarch64-unknown-linux-ohos'; 'x86_64' = 'x86_64-unknown-linux-ohos' }[$Abi]
$enc = New-Object Text.UTF8Encoding $false
$t0 = Get-Date

# 1. app.json5 from brand.json (+ test build number)
& "$PSScriptRoot\apply-brand.ps1" | Out-Null
$brand = Get-Content "$root\brand.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$versionCode = [int]$brand.versionCode + $Build
$versionName = if ($Build -gt 0) { "$($brand.versionName)-b$Build" } else { $brand.versionName }
if ($Diag) { $versionName += '-diag' }
$appJson = "$app\AppScope\app.json5"
$t = [IO.File]::ReadAllText($appJson) -replace '("versionCode"\s*:\s*)\d+', "`${1}$versionCode" -replace '("versionName"\s*:\s*")[^"]*(")', "`${1}$versionName`${2}"
[IO.File]::WriteAllText($appJson, $t, $enc)

# 2. Rust core staticlib for the chosen ABI
. "$PSScriptRoot\rust-ohos-env.ps1"
Push-Location "$root\core"
cargo build --release --target $triple
$code = $LASTEXITCODE
Pop-Location
if ($code -ne 0) { throw "cargo build failed ($triple)" }
$libDir = "$entry\src\main\cpp\libs\$Abi"
New-Item -ItemType Directory -Force $libDir | Out-Null
Get-ChildItem "$entry\src\main\cpp\libs" -Directory | Where-Object { $_.Name -ne $Abi } | Remove-Item -Recurse -Force
Copy-Item "$root\core\target\$triple\release\libnotegen_core.a" $libDir -Force

# 3. rawfile: shim, frontend zip + build id, diagnostics marker
New-Item -ItemType Directory -Force "$raw\shim" | Out-Null
Copy-Item "$app\shim\tauri-shim.js" "$raw\shim\tauri-shim.js" -Force
Get-ChildItem $raw -Force | Where-Object { $_.Name -notin @('shim', 'web.zip', 'web.ver') } | Remove-Item -Recurse -Force
if (-not $NoWeb -or -not (Test-Path "$raw\web.zip")) {
  if (-not (Test-Path "$root\upstream\out\index.html")) { throw 'upstream/out missing: run pnpm build in upstream first (STATUS has the steps)' }
  # Entry names use "/" and never contain "../" (js-apis-zlib: such entries fail with 900003).
  python "$PSScriptRoot\zip-dir.py" "$root\upstream\out" "$raw\web.zip" --exclude .map
  if ($LASTEXITCODE -ne 0) { throw 'zip failed' }
}
# Build id = first 40 bits of the zip's SHA-256 as 13 decimal digits; also the ResponseDataID for CodeCache
# (web-resource-interception-request-mgmt: at most 13 digits, must change when the JS changes).
$sha = (Get-FileHash "$raw\web.zip" -Algorithm SHA256).Hash
$id = ([Convert]::ToUInt64($sha.Substring(0, 10), 16)).ToString().PadLeft(13, '0')
[IO.File]::WriteAllText("$raw\web.ver", $id, $enc)
if ($Diag) { [IO.File]::WriteAllText("$raw\diag.json", '{"diag":true}', $enc) }

# 4. abiFilters for this build only, restored afterwards
$bp = "$entry\build-profile.json5"
$bpText = [IO.File]::ReadAllText($bp)
[IO.File]::WriteAllText($bp, ($bpText -replace '"abiFilters":\s*\[[^\]]*\]', "`"abiFilters`": [`"$Abi`"]"), $enc)
try {
  . "$PSScriptRoot\env.ps1"
  Push-Location $app
  ohpm install
  if ($LASTEXITCODE -ne 0) { throw 'ohpm install failed' }
  hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default -p buildMode=$Mode --no-daemon
  if ($LASTEXITCODE -ne 0) { throw "hvigor failed ($LASTEXITCODE)" }
} finally {
  Pop-Location
  [IO.File]::WriteAllText($bp, $bpText, $enc)
  & "$PSScriptRoot\apply-brand.ps1" | Out-Null
}

$hap = Get-ChildItem "$entry\build" -Recurse -Filter *.hap | Sort-Object LastWriteTime -Descending | Select-Object -First 1
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::OpenRead($hap.FullName)
$z.Entries | Where-Object { $_.FullName -like 'libs/*' -or $_.FullName -like '*rawfile/web.zip' } | ForEach-Object { "  {0}  stored={1:N0}  size={2:N0}" -f $_.FullName, $_.CompressedLength, $_.Length }
$z.Dispose()
"HAP: $($hap.FullName) {0:N0} bytes | $versionName ($versionCode) | $Abi $Mode$(if ($Diag) { ' diag' }) | web $id | {1:N0} s" -f $hap.Length, ((Get-Date) - $t0).TotalSeconds
