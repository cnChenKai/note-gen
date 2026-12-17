# V-03: build Rust staticlib -> copy into the probe's cpp/libs -> hvigor assembleHap -> inspect HAP.
# Usage: .\tools\build-v03.ps1 [-Profile release]
# -Mode release: 云调试只接受 release 包（「云调试 FAQ」）；-p buildMode 依据「搭建流水线」(API 26.0.0)
# -Abi: arm64-v8a for devices, x86_64 for the Windows x86 emulator (「设备支持类型」, API 26.0.0). The ABIs built here
# must match externalNativeOptions.abiFilters in probes/v03-napi/entry/build-profile.json5.
param([string]$Profile = 'release', [ValidateSet('debug','release')][string]$Mode = 'debug',
  [string[]]$Abi = @('arm64-v8a', 'x86_64'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$probe = "$root\probes\v03-napi"
$triple = @{ 'arm64-v8a' = 'aarch64-unknown-linux-ohos'; 'x86_64' = 'x86_64-unknown-linux-ohos' }

. "$PSScriptRoot\rust-ohos-env.ps1"
$dir = if ($Profile -eq 'dev') { 'debug' } else { $Profile }
foreach ($a in $Abi) {
  Push-Location "$probe\rust"
  cargo build --target $triple[$a] --profile $Profile
  if ($LASTEXITCODE -ne 0) { Pop-Location; throw "cargo build failed ($a)" }
  Pop-Location
  $lib = "$probe\rust\target\$($triple[$a])\$dir\libng_v03.a"
  $dst = "$probe\entry\src\main\cpp\libs\$a"
  New-Item -ItemType Directory -Force $dst | Out-Null
  Copy-Item $lib $dst -Force
  "staticlib $a : {0:N0} bytes" -f (Get-Item $lib).Length
}

. "$PSScriptRoot\env.ps1"
Push-Location $probe
ohpm install
if ($LASTEXITCODE -ne 0) { Pop-Location; throw "ohpm install failed" }
hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default -p buildMode=$Mode --no-daemon
$code = $LASTEXITCODE
Pop-Location
if ($code -ne 0) { throw "hvigor failed ($code)" }

$hap = Get-ChildItem "$probe\entry\build" -Recurse -Filter *.hap | Sort-Object LastWriteTime -Descending | Select-Object -First 1
"HAP: $($hap.FullName) {0:N0} bytes" -f $hap.Length
Add-Type -AssemblyName System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::OpenRead($hap.FullName)
$z.Entries | Where-Object { $_.FullName -like 'libs/*' } | ForEach-Object { "  {0}  stored={1:N0}  size={2:N0}" -f $_.FullName, $_.CompressedLength, $_.Length }
$z.Dispose()
$so = Get-ChildItem "$probe\entry\build" -Recurse -Filter libentry.so | Where-Object { $_.FullName -match 'arm64-v8a' } | Select-Object -First 1
if ($so) {
  $re = "$env:DEVECO_SDK_HOME\default\openharmony\native\llvm\bin\llvm-readelf.exe"
  "libentry.so: $($so.FullName) {0:N0} bytes" -f $so.Length
  & $re -d $so.FullName | Select-String 'SONAME|NEEDED'
}
