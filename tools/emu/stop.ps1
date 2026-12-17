# 关闭模拟器。  .\tools\emu\stop.ps1 [-Name jb-phone-26]
# 依据: 「通过命令行使用模拟器」关闭模拟器（Emulator -stop {名称}），API 26.0.0。
param([string]$Name = 'jb-phone-26')
. "$PSScriptRoot\emu-env.ps1"
$r = Invoke-Emu @('-stop', $Name) 120
$r.Text
$pidFile = Join-Path $EmuLogDir "$Name.pid"
if (Test-Path $pidFile) {
  $id = [int](Get-Content $pidFile)
  $p = Get-Process -Id $id -ErrorAction SilentlyContinue
  if ($p) { if (-not $p.WaitForExit(60000)) { $p.Kill(); "killed emulator process $id after 60 s" } }
  Remove-Item $pidFile
}
Remove-Item (Join-Path $EmuLogDir 'target.txt') -ErrorAction SilentlyContinue
"stopped $Name"
