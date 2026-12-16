# V-05..V-08: build the ArkWeb probe HAP (probes/arkweb).
# Usage: .\tools\build-arkweb.ps1 [-Mode release] [-WithFrontend]
#   -WithFrontend packs upstream/out (the real NoteGen frontend, no *.map) into rawfile/web for V-05.
# -p buildMode: cloud debug accepts release-signed packages only (agc-clouddebug-faq, MCP C12);
#   the hvigor command line follows「命令行构建应用」ide-hmos-command-line-building-app (API 26.0.0).
param([ValidateSet('debug','release')][string]$Mode = 'release', [switch]$WithFrontend)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$probe = "$root\probes\arkweb"
$raw = "$probe\entry\src\main\resources\rawfile"

& "$PSScriptRoot\apply-brand.ps1" | Out-Null   # bundleName comes from brand.json only
New-Item -ItemType Directory -Force "$raw\shim" | Out-Null
Copy-Item "$root\harmony\shim\tauri-shim.js" "$raw\shim\tauri-shim.js" -Force
# Remove a previous frontend copy (everything in rawfile/web except the committed probe/ folder).
Get-ChildItem "$raw\web" -Force | Where-Object { $_.Name -ne 'probe' } | Remove-Item -Recurse -Force
if ($WithFrontend) {
  if (-not (Test-Path "$root\upstream\out\index.html")) { throw "upstream/out missing: run pnpm build in upstream first" }
  robocopy "$root\upstream\out" "$raw\web" /E /XF *.map /XD probe /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "robocopy failed $LASTEXITCODE" }
  $global:LASTEXITCODE = 0
}
"rawfile files: {0}" -f (Get-ChildItem $raw -Recurse -File | Measure-Object).Count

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
