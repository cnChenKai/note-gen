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
  $text = ((Get-Content $out -Raw -Encoding utf8) + (Get-Content $err -Raw -Encoding utf8)).Trim()
  Remove-Item $out, $err -ErrorAction SilentlyContinue
  [pscustomobject]@{ Code = $p.ExitCode; Text = $text }
}

function Invoke-Emu([string[]]$EmuArgs, [int]$TimeoutSec = 120) { Invoke-Tool -Exe $EmuExe -ToolArgs $EmuArgs -TimeoutSec $TimeoutSec }
function Invoke-Hdc([string[]]$HdcArgs, [int]$TimeoutSec = 60) { Invoke-Tool -Exe $Hdc -ToolArgs $HdcArgs -TimeoutSec $TimeoutSec }

# Instances as objects (Emulator -list -details prints JSON).
function Get-EmuInstances {
  $r = Invoke-Emu @('-list', '-details') 60
  $i = $r.Text.IndexOf('[')
  if ($i -lt 0) { return @() }
  try { @($r.Text.Substring($i) | ConvertFrom-Json) } catch { @() }
}
