# M1 kill test on the emulator (PLAN §8, V-10 method on the device): the diagnostics build saves a store and a
# note in a loop through the app's real save path (diag/KillTest.ets); this script kills the app process at a
# random moment, starts it again (the new process checks both files and the frontend's own store.json, then keeps
# writing), and repeats. Result lines are in the app's appdata/killtest/results.jsonl and in hilog ([KILLTEST]).
#   .\tools\emu\m1-killtest.ps1 [-Kills 100] [-Out docs\audit\emu\m1-killtest]
# Kill: `aa force-stop` (aa-tool, API 26.0.0; shell may not kill -9 an app process). Start: aa start --ps killtest
# pc|pc-reset (want parameters, aa-tool).
param([int]$Kills = 100, [string]$Out = '', [int]$MinMs = 1200, [int]$MaxMs = 4000)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\m1-lib.ps1"
$root = Split-Path (Split-Path $PSScriptRoot)
if (-not $Out) { $Out = Join-Path $root "docs\audit\emu\m1-killtest\$(Get-Date -Format 'yyyyMMdd-HHmm')" }
New-Item -ItemType Directory -Force $Out | Out-Null
$t = Get-EmuTarget
$t0 = Get-Date
foreach ($a in @(@('-G', '16M'), @('-Q', 'pidoff'), @('-Q', 'domainoff'), @('-r'))) { Invoke-Hdc (@('-t', $t, 'shell', 'hilog') + $a) 20 | Out-Null }
Stop-App | Out-Null; Start-Sleep 2
Start-App @('--ps', 'killtest', 'pc-reset') | Out-Null
$rand = New-Object Random
$methods = @{}
$delays = @()
for ($i = 1; $i -le $Kills; $i++) {
  $d = $rand.Next($MinMs, $MaxMs)
  $delays += $d
  Start-Sleep -Milliseconds $d
  # `kill -9` from hdc shell is refused for app processes (shell uid, emulator run 2026-12-17), so the kill is
  # `aa force-stop` = "通过bundleName强制停止一个进程" (aa-tool).
  $how = 'none'
  if (Get-AppPid) { Stop-App | Out-Null; $how = 'aa force-stop' }
  $methods[$how] = 1 + [int]$methods[$how]
  Start-Sleep -Milliseconds 500
  Start-App @('--ps', 'killtest', 'pc') | Out-Null
  if ($i % 10 -eq 0) { "kill $i/$Kills ($how) after $d ms, $([int]((Get-Date) - $t0).TotalSeconds) s" }
}
Start-Sleep 4
# The app's own record (appdata/killtest/results.jsonl, appended + fsynced by the core before each new write loop),
# read through the bridge of the last, still running process; hilog would rotate over 100 app starts.
if (-not (Connect-DevTools 40)) { throw 'DevTools not reachable for the final read' }
$lines = (Read-AppFile 'killtest/results.jsonl') -split "`n" | Where-Object { $_.Trim().StartsWith('{') }
$lines | Set-Content (Join-Path $Out 'results.jsonl') -Encoding utf8
$rows = @($lines | ForEach-Object { $_ | ConvertFrom-Json } | Where-Object { $_.iter -gt 0 })
$sum = [ordered]@{
  kills = $Kills; method = $methods; checked = $rows.Count
  storeBad = @($rows | Where-Object { $_.store -eq 'bad' }).Count
  storeMissing = @($rows | Where-Object { $_.store -eq 'missing' }).Count
  noteBad = @($rows | Where-Object { $_.note -eq 'bad' }).Count
  noteMissing = @($rows | Where-Object { $_.note -eq 'missing' }).Count
  realStoreBad = @($rows | Where-Object { $_.realStore -eq 'bad' }).Count
  killedMidWrite = @($rows | Where-Object { $_.tmpLeft -gt 0 }).Count
  maxN = ($rows | Measure-Object -Property lastN -Maximum).Maximum
  delayMs = [ordered]@{ min = ($delays | Measure-Object -Minimum).Minimum; max = ($delays | Measure-Object -Maximum).Maximum }
  seconds = [int]((Get-Date) - $t0).TotalSeconds
}
$sum.pass = ($sum.checked -ge $Kills) -and ($sum.storeBad + $sum.storeMissing + $sum.noteBad + $sum.noteMissing + $sum.realStoreBad -eq 0)
Stop-App | Out-Null
$sum | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $Out 'summary.json') -Encoding utf8
$sum | ConvertTo-Json -Depth 4
