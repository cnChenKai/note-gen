# 把上游前端产物 (upstream/out) 与 shim 复制进鸿蒙工程 rawfile。用法: .\tools\sync-web.ps1 [-Minimal]
# -Minimal: 只放诊断页，不放真前端 (用于验证 ArkWeb 能力)
param([switch]$Minimal)
$root = Resolve-Path "$PSScriptRoot\.."
$raw = "$root\harmony\entry\src\main\resources\rawfile"
if (Test-Path $raw) { Remove-Item $raw -Recurse -Force }
New-Item -ItemType Directory -Force "$raw\web", "$raw\shim" | Out-Null
Copy-Item "$root\harmony\shim\tauri-shim.js" "$raw\shim\tauri-shim.js"
Copy-Item "$root\harmony\shim\diag.html" "$raw\web\diag.html"
if (-not $Minimal) {
  if (-not (Test-Path "$root\upstream\out\index.html")) { throw "先在 upstream 里执行 pnpm build" }
  # robocopy 退出码 <8 为成功；/XF 排除 sourcemap
  robocopy "$root\upstream\out" "$raw\web" /E /XF *.map /NFL /NDL /NJH /NJS /NP | Out-Null
  if ($LASTEXITCODE -ge 8) { throw "robocopy failed $LASTEXITCODE" }
  $global:LASTEXITCODE = 0
}
$n = (Get-ChildItem $raw -Recurse -File | Measure-Object).Count
"rawfile files: $n"
