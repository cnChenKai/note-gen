# 读出当前界面上最长的一段文字（探针的日志面板）存成 panel.txt，并截图存成 <Name>.png。
#   .\tools\emu\panel.ps1 -Out docs\audit\emu\run-01\probe7 [-Name screen2]
# 依据: uitest dumpLayout -p / screenCap -p（uitest-guidelines），hdc file recv（hdc 指南），API 26.0.0。
param([Parameter(Mandatory)][string]$Out, [string]$Name = '', [switch]$Print)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$t = (Get-Content (Join-Path $EmuLogDir 'target.txt')).Trim()
New-Item -ItemType Directory -Force $Out | Out-Null
$o = (Resolve-Path $Out).Path
Invoke-Hdc @('-t', $t, 'shell', 'uitest', 'dumpLayout', '-p', '/data/local/tmp/jb-layout.json') 60 | Out-Null
$lj = Join-Path $o (($Name ? $Name : 'layout') + '.json')
Invoke-Hdc @('-t', $t, 'file', 'recv', '/data/local/tmp/jb-layout.json', $lj) 60 | Out-Null
$j = Get-Content $lj -Raw -Encoding utf8
$texts = [regex]::Matches($j, '"text"\s*:\s*"((?:[^"\\]|\\.)*)"') | ForEach-Object { $_.Groups[1].Value }
$long = $texts | Sort-Object Length -Descending | Select-Object -First 1
# The match is the inside of a JSON string literal; wrap it back in quotes to unescape \n, \" and \uXXXX.
$panel = '"' + $long + '"' | ConvertFrom-Json
$pf = Join-Path $o (($Name ? "$Name-" : '') + 'panel.txt')
$panel | Set-Content $pf -Encoding utf8
if ($Name) {
  Invoke-Hdc @('-t', $t, 'shell', 'uitest', 'screenCap', '-p', '/data/local/tmp/jb-shot.png') 60 | Out-Null
  Invoke-Hdc @('-t', $t, 'file', 'recv', '/data/local/tmp/jb-shot.png', (Join-Path $o "$Name.png")) 60 | Out-Null
}
if ($Print) { $panel }
$pf
