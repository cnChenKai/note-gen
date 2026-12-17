# V-17/V-18: build the capability probe HAP (probes/caps). Usage: .\tools\build-caps.ps1 [-Mode release]
# hvigor command line: 「命令行构建应用」ide-hmos-command-line-building-app (API 26.0.0).
param([ValidateSet('debug','release')][string]$Mode = 'release')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$probe = "$root\probes\caps"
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
