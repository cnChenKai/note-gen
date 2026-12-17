# V-14: 读应用主进程和 ArkWeb 渲染进程的 PSS（KB）。模拟器上的数值只能看相对差异（「模拟器与真机的差异」·性能差异）。
#   .\tools\emu\mem.ps1 [-Bundle com.mubibai.jotbrew]
# 依据: hidumper --mem <pid>，取 Total 行的 Pss（hidumper 指南；「前台峰值内存」检测规则 ide-peak-foreground-memory-usage-0418
# 用的就是这个字段，≤1500MB），API 26.0.0。进程名: 主进程是包名截断形式，渲染进程是 "<包名>:render"（ps -A 实测）。
param([string]$Bundle = 'com.mubibai.jotbrew')
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$t = Get-EmuTarget
$short = $Bundle.Substring([Math]::Max(0, $Bundle.Length - 15))   # ps shows the last 15 chars of the name
$rows = (Invoke-Hdc @('-t', $t, 'shell', 'ps', '-A') 30).Text -split "`n" | Where-Object { $_ -match [regex]::Escape($Bundle.Split('.')[-1]) }
$out = foreach ($r in $rows) {
  $f = ($r.Trim() -split '\s+')
  $procPid = $f[0]; $name = $f[-1]
  $m = (Invoke-Hdc @('-t', $t, 'shell', 'hidumper', '--mem', $procPid) 60).Text
  $total = ($m -split "`n" | Where-Object { $_ -match '^\s*Total\s+\d' } | Select-Object -First 1)
  $pss = if ($total) { [int](($total.Trim() -split '\s+')[1]) } else { $null }
  [pscustomobject]@{ pid = $procPid; name = $name; pssKB = $pss; pssMB = if ($pss) { [math]::Round($pss / 1024, 1) } else { $null } }
}
$out
