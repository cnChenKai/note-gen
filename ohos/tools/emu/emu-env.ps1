# 本机模拟器命令行环境（只在当前进程里设置，不改系统）。用法: . .\tools\emu\emu-env.ps1
# 依据（API 26.0.0，huawei-dev-knowledge MCP，2026-12-17 查）:
#   模拟器工具（Emulator）           https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-commandline-emulator
#   通过命令行使用模拟器             https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-emulator-command-line
#   hdc                              https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/hdc
# 本机: Command Line Tools 26.0.1.450，Emulator 26.0.1.200。
$EmuHome = 'C:\Users\yxxck\HarmonyOS\command-line-tools'
$EmuExe = "$EmuHome\emulator\Emulator.exe"
$Hdc = "$EmuHome\sdk\default\openharmony\toolchains\hdc.exe"
$EmuImageRoot = 'C:\Users\yxxck\HarmonyOS\emu-images'
$EmuInstancePath = 'C:\Users\yxxck\HarmonyOS\emu-instances'
$EmuLogDir = 'C:\Users\yxxck\HarmonyOS\emu-logs'
# 直连下载慢或失败时设成 'http://127.0.0.1:10808'（Emulator -install/-imageList 的 -http_proxy 参数）。
$EmuProxy = ''
foreach ($d in @($EmuImageRoot, $EmuInstancePath, $EmuLogDir)) { if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force $d | Out-Null } }
$script:EmuEmptyIn = Join-Path $EmuLogDir 'empty-stdin.txt'
if (-not (Test-Path $script:EmuEmptyIn)) { '' | Set-Content $script:EmuEmptyIn }

function Format-EmuArg([string]$a) { if ($a -match '[\s()]' -and $a -notmatch '^".*"$') { '"' + $a + '"' } else { $a } }

# Run a console tool with a hard timeout and no interactive stdin (prompts get an empty answer instead of hanging).
function Invoke-Tool {
  param([Parameter(Mandatory)][string]$Exe, [string[]]$ToolArgs = @(), [int]$TimeoutSec = 120)
  $id = [guid]::NewGuid().ToString('N').Substring(0, 8)
  $out = Join-Path $EmuLogDir "run-$id.out"; $err = "$out.err"
  $argLine = ($ToolArgs | ForEach-Object { Format-EmuArg $_ }) -join ' '
  $p = Start-Process -FilePath $Exe -ArgumentList $argLine -NoNewWindow -PassThru -RedirectStandardInput $script:EmuEmptyIn -RedirectStandardOutput $out -RedirectStandardError $err
  if (-not $p.WaitForExit($TimeoutSec * 1000)) {
    try { $p.Kill() } catch {}
    throw "timeout after $TimeoutSec s: $(Split-Path $Exe -Leaf) $argLine"
  }
  $o = Get-Content $out -Raw -Encoding utf8; $e = Get-Content $err -Raw -Encoding utf8
  $text = "$o`n$e".Trim()
  Remove-Item $out, $err -ErrorAction SilentlyContinue
  [pscustomobject]@{ Code = $p.ExitCode; Text = $text }
}

function Invoke-Emu([string[]]$EmuArgs, [int]$TimeoutSec = 120) { Invoke-Tool -Exe $EmuExe -ToolArgs $EmuArgs -TimeoutSec $TimeoutSec }
function Invoke-Hdc([string[]]$HdcArgs, [int]$TimeoutSec = 60) { Invoke-Tool -Exe $Hdc -ToolArgs $HdcArgs -TimeoutSec $TimeoutSec }

function Get-EmuTarget { (Get-Content (Join-Path $EmuLogDir 'target.txt')).Trim() }

# Current UI tree as a flat list of {text, type, bounds, cx, cy} (uitest dumpLayout -p, uitest-guidelines API 26.0.0).
function Get-UiNodes {
  $t = Get-EmuTarget
  Invoke-Hdc @('-t', $t, 'shell', 'uitest', 'dumpLayout', '-p', '/data/local/tmp/jb-ui.json') 60 | Out-Null
  $f = Join-Path $EmuLogDir 'ui.json'
  Invoke-Hdc @('-t', $t, 'file', 'recv', '/data/local/tmp/jb-ui.json', $f) 60 | Out-Null
  $root = Get-Content $f -Raw -Encoding utf8 | ConvertFrom-Json -Depth 200
  $acc = [System.Collections.Generic.List[object]]::new()
  $stack = [System.Collections.Generic.Stack[object]]::new(); $stack.Push($root)
  while ($stack.Count) {
    $n = $stack.Pop(); $a = $n.attributes
    if ($a -and $a.bounds -match '\[(\d+),(\d+)\]\[(\d+),(\d+)\]') {
      $acc.Add([pscustomobject]@{ text = $a.text; type = $a.type; id = $a.id; bounds = $a.bounds
        cx = [int](([int]$Matches[1] + [int]$Matches[3]) / 2); cy = [int](([int]$Matches[2] + [int]$Matches[4]) / 2) })
    }
    foreach ($c in $n.children) { $stack.Push($c) }
  }
  $acc
}

# Tap the first node whose text equals (or with -Like, matches) $Text. Returns the node, or throws.
function Invoke-UiTap([string]$Text, [switch]$Like, [string]$Type = '') {
  $n = Get-UiNodes | Where-Object { ($Like ? ($_.text -like $Text) : ($_.text -eq $Text)) -and (-not $Type -or $_.type -eq $Type) } | Select-Object -First 1
  if (-not $n) { throw "no UI node with text '$Text'" }
  Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'uitest', 'uiInput', 'click', "$($n.cx)", "$($n.cy)") 30 | Out-Null
  $n
}

# Screenshot to an absolute local path. hdc resolves a relative local path against the hdc server's directory, not
# ours, so always pass absolute paths; use a fresh device file each time.
function Save-EmuShot([string]$Path) {
  $t = Get-EmuTarget
  $dev = "/data/local/tmp/jb-$([guid]::NewGuid().ToString('N').Substring(0, 6)).png"
  $abs = [IO.Path]::GetFullPath($Path, (Get-Location).Path)
  Invoke-Hdc @('-t', $t, 'shell', 'uitest', 'screenCap', '-p', $dev) 60 | Out-Null
  Invoke-Hdc @('-t', $t, 'file', 'recv', $dev, $abs) 60 | Out-Null
  # The local file can appear a few seconds after "FileTransfer finish"; wait for it before using it.
  for ($i = 0; $i -lt 30 -and -not (Test-Path $abs); $i++) { Start-Sleep -Milliseconds 500 }
  Invoke-Hdc @('-t', $t, 'shell', 'rm', $dev) 20 | Out-Null
  $abs
}

function Invoke-UiClick([int]$X, [int]$Y) { Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'uitest', 'uiInput', 'click', "$X", "$Y") 30 | Out-Null }

# Instances as objects (Emulator -list -details prints JSON).
function Get-EmuInstances {
  # -list alone only sees the default (DevEco Studio) instance path; with our own -instancePath it must be passed
  # here too (accepted by Emulator 26.0.1.200 though `-help -list` does not show it).
  $r = Invoke-Emu @('-list', '-details', '-instancePath', $EmuInstancePath) 60
  $i = $r.Text.IndexOf('[')
  if ($i -lt 0) { return @() }
  try { @($r.Text.Substring($i) | ConvertFrom-Json) } catch { @() }
}
