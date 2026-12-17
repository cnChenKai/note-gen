# 在已启动的模拟器上: 卸载旧包 → 装 HAP → 启动 → 等待 → 截图 → 取日志。
#   .\tools\emu\run-hap.ps1 -Hap <unsigned.hap> -Out docs\audit\emu\<name> [-WaitSec 40] [-LogFilter '\[PROBE\]']
# 模拟器装未签名的包；装不了签名 Profile 类型为"发布"的包（Ability Kit 简介·模拟器支持情况，API 26.0.0），
# 所以这里用构建出来的 entry-default-unsigned.hap。
# 命令依据（API 26.0.0）: hdc install/uninstall（hdc 指南「应用管理」）；aa start -a -b（aa-tool）；
# uitest screenCap -p（uitest-guidelines）；hdc file recv（hdc 指南）；hilog -x 非阻塞读完缓冲区（hilog 指南）；
# bm dump -n 查包信息（bm-tool）。
param(
  [Parameter(Mandatory)][string]$Hap,
  [Parameter(Mandatory)][string]$Out,
  [string]$Bundle = 'com.mubibai.jotbrew',
  [string]$Ability = 'EntryAbility',
  [int]$WaitSec = 40,
  [string]$LogFilter = '',
  [switch]$KeepData          # 不先卸载（测"重启后数据还在"时用）
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$tf = Join-Path $EmuLogDir 'target.txt'
if (-not (Test-Path $tf)) { throw 'no running emulator; run start.ps1' }
$t = (Get-Content $tf).Trim()
New-Item -ItemType Directory -Force $Out | Out-Null
$hapFull = (Resolve-Path $Hap).Path
$sum = [ordered]@{ hap = $hapFull; size = (Get-Item $hapFull).Length; target = $t }

if (-not $KeepData) { $sum.uninstall = (Invoke-Hdc @('-t', $t, 'uninstall', $Bundle) 60).Text }
$sum.install = (Invoke-Hdc @('-t', $t, 'install', '-r', $hapFull) 180).Text
$sum.start = (Invoke-Hdc @('-t', $t, 'shell', 'aa', 'start', '-a', $Ability, '-b', $Bundle) 60).Text
$t0 = Get-Date
Start-Sleep $WaitSec
$sum.waited = [int]((Get-Date) - $t0).TotalSeconds
$shot = "/data/local/tmp/jb-$([guid]::NewGuid().ToString('N').Substring(0,6)).png"
$sum.screenCap = (Invoke-Hdc @('-t', $t, 'shell', 'uitest', 'screenCap', '-p', $shot) 60).Text
$sum.recv = (Invoke-Hdc @('-t', $t, 'file', 'recv', $shot, (Join-Path (Resolve-Path $Out) 'screen.png')) 60).Text
Invoke-Hdc @('-t', $t, 'shell', 'rm', $shot) 20 | Out-Null
# hilog drops lines under its per-process flow control, so also read the probe's on-screen panel from the UI tree
# (uitest dumpLayout -p, uitest-guidelines API 26.0.0): the longest "text" attribute is the log panel.
& "$PSScriptRoot\panel.ps1" -Out $Out | Out-Null
$log = (Invoke-Hdc @('-t', $t, 'shell', 'hilog', '-x') 120).Text
$log | Set-Content (Join-Path $Out 'hilog-all.txt') -Encoding utf8
if ($LogFilter) { ($log -split "`n" | Select-String -Pattern $LogFilter | ForEach-Object { $_.Line }) | Set-Content (Join-Path $Out 'hilog-filtered.txt') -Encoding utf8 }
$sum.bundle = ((Invoke-Hdc @('-t', $t, 'shell', 'bm', 'dump', '-n', $Bundle) 60).Text -split "`n" | Select-String -Pattern '"versionCode"|"versionName"|"compatibleVersion"|"targetVersion"' | ForEach-Object { $_.Line.Trim() }) -join ' '
$sum | ConvertTo-Json | Set-Content (Join-Path $Out 'run.json') -Encoding utf8
$sum | Format-List | Out-String -Width 200
