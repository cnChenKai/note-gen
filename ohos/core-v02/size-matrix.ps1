. "$PSScriptRoot\..\tools\rust-ohos-env.ps1"
Set-Location $PSScriptRoot
$log = "$PSScriptRoot\..\.toolchain\v02-size.log"
"start $(Get-Date -Format o)" | Set-Content $log
foreach ($p in 'release','upstream','min-s','min-z','min-s-abort','min-z-abort') {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  cargo build --target aarch64-unknown-linux-ohos --profile $p *> "$PSScriptRoot\..\.toolchain\v02-build-$p.log"
  $code = $LASTEXITCODE
  $so = "target\aarch64-unknown-linux-ohos\$p\libcore_v02.so"
  $len = if (Test-Path $so) { (Get-Item $so).Length } else { -1 }
  "$p exit=$code bytes=$len secs=$([int]$sw.Elapsed.TotalSeconds)" | Add-Content $log
}
"end $(Get-Date -Format o)" | Add-Content $log
