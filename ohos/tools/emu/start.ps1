# 启动一个模拟器并等到能用 hdc 操作。一次只开一个: 已有实例在运行就停下。
#   .\tools\emu\start.ps1 [-Name jb_phone_26] [-BootTimeoutSec 300]
# 依据: 「通过命令行使用模拟器」启动模拟器（-start/-instancePath/-imageRoot）；「模拟器工具（Emulator）」在模拟器上推包调试
# （模拟器 hdc 地址 127.0.0.1:5555，占用时 +2 递增；未连接时 hdc tconn）。API 26.0.0。
param([string]$Name = 'jb_phone_26', [int]$BootTimeoutSec = 300)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$all = Get-EmuInstances
$me = $all | Where-Object { $_.name -eq $Name }
if (-not $me) { throw "no instance $Name; run setup.ps1 first" }
$running = $all | Where-Object { "$($_.isRunning)" -eq 'true' }
if ($running) { throw "already running: $(($running | ForEach-Object name) -join ', '); stop it first (one emulator at a time)" }

$log = Join-Path $EmuLogDir "start-$Name.log"
$argLine = (@('-start', $Name, '-instancePath', $EmuInstancePath, '-imageRoot', $EmuImageRoot) | ForEach-Object { Format-EmuArg $_ }) -join ' '
# The emulator keeps running as its own window; do not wait on it.
$p = Start-Process $EmuExe -ArgumentList $argLine -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Minimized
$p.Id | Set-Content (Join-Path $EmuLogDir "$Name.pid")
$target = ''
$deadline = (Get-Date).AddSeconds($BootTimeoutSec)
while ((Get-Date) -lt $deadline) {
  Start-Sleep 5
  if ($p.HasExited) { throw "emulator exited ($($p.ExitCode)); see $log" }
  $port = if ("$($me.'hw.hdc.port')" -match '^\d+$') { $me.'hw.hdc.port' } else { 5555 }   # "notset" -> default 5555
  $t = "127.0.0.1:$port"
  # The first hdc call also starts the hdc server, which can take longer than later calls.
  $l = (Invoke-Hdc @('list', 'targets') 60).Text
  if ($l -notmatch [regex]::Escape($t)) { Invoke-Hdc @('tconn', $t) 60 | Out-Null; continue }
  # Ready when the bundle manager answers. shortcut: a boot-completed system parameter would be cleaner, but its
  # name is not in the docs we have (param tool doc lists only get/set); upgrade when a documented one is found.
  $b = Invoke-Hdc @('-t', $t, 'shell', 'bm', 'dump', '-a') 30
  if ($b.Text -match 'com\.') { $target = $t; break }
}
if (-not $target) { throw "not ready after $BootTimeoutSec s; see $log" }
$target | Set-Content (Join-Path $EmuLogDir 'target.txt')
"ready $Name at $target ($([int]((Get-Date) - $p.StartTime).TotalSeconds) s)"
