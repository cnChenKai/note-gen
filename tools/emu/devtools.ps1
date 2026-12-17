# Forward the app's ArkWeb DevTools socket to tcp:9222 (diagnostics build only; release builds keep it off).
#   .\tools\emu\devtools.ps1 [-Port 9222] [-WaitSec 30]      then: node tools\emu\cdp.mjs "<js>"
# Waits until the running app process has its webview_devtools_remote_<pid> socket, replaces any old rule on
# the port, and forwards it.
# 依据: 「使用DevTools工具调试前端页面」 hdc shell cat /proc/net/unix | grep webview_devtools_remote_<pid>;
#   hdc fport tcp:<port> localabstract:webview_devtools_remote_<pid>; hdc fport ls / rm (web-debugging-with-devtools, API 26.0.0)
param([int]$Port = 9222, [int]$WaitSec = 30)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$t = Get-EmuTarget
$deadline = (Get-Date).AddSeconds($WaitSec)
$p = $null
while ((Get-Date) -lt $deadline) {
  $appPid = ((Invoke-Hdc @('-t', $t, 'shell', 'pidof', 'com.mubibai.jotbrew') 20).Text -split '\s+' | Where-Object { $_ -match '^\d+$' } | Select-Object -First 1)
  if ($appPid) {
    $socks = (Invoke-Hdc @('-t', $t, 'shell', 'cat', '/proc/net/unix') 30).Text
    if ($socks -match "webview_devtools_remote_$appPid\b") { $p = $appPid; break }
  }
  Start-Sleep -Milliseconds 700
}
if (-not $p) { throw 'no webview_devtools_remote socket for the running app (is a diagnostics build running?)' }
# `hdc fport ls` occasionally hangs (emulator, 2026-12-17); a stale rule is then left for the add to replace.
try {
  (Invoke-Hdc @('-t', $t, 'fport', 'ls') 10).Text -split "`n" | Where-Object { $_ -match "tcp:$Port\s" } | ForEach-Object {
    $parts = @($_.Trim() -split '\s+' | Where-Object { $_ -match '^(tcp|localabstract):' })
    if ($parts.Count -ge 2) { Invoke-Hdc (@('-t', $t, 'fport', 'rm') + $parts[0..1]) 10 | Out-Null }
  }
} catch { Write-Warning "fport ls/rm: $($_.Exception.Message)" }
(Invoke-Hdc @('-t', $t, 'fport', "tcp:$Port", "localabstract:webview_devtools_remote_$p") 20).Text
"devtools of pid $p on 127.0.0.1:$Port"
