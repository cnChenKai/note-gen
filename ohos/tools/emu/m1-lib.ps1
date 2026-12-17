# Helpers for the M1 emulator tests (diagnostics build). Dot-source: . .\tools\emu\m1-lib.ps1
# Page access goes through ArkWeb DevTools (devtools.ps1 + cdp.mjs); taps and keys are real input via uitest.
# 依据: uitest uiInput click / keyEvent Back（uitest-guidelines）、aa start / force-stop（aa-tool）、hdc fport
#   （web-debugging-with-devtools）(API 26.0.0)
. "$PSScriptRoot\emu-env.ps1"
$script:Bundle = 'com.mubibai.jotbrew'
$script:Node = "$EmuHome\tool\node\node.exe"
$script:Dpr = 3.5
$script:WebTop = 137

function Cdp([string]$Js, [int]$TimeoutMs = 20000) {
  $env:CDP_TIMEOUT_MS = "$TimeoutMs"
  $out = & $script:Node "$PSScriptRoot\cdp.mjs" $Js 2>&1
  ($out | Out-String).Trim()
}

function Wait-Cdp([string]$Js, [int]$TimeoutSec = 30, [string]$Want = 'true') {
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    try { if ((Cdp $Js 5000) -eq $Want) { return $true } } catch {}
    Start-Sleep -Milliseconds 500
  }
  $false
}

function Connect-DevTools([int]$TimeoutSec = 60) {
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    try { & "$PSScriptRoot\devtools.ps1" -WaitSec 15 | Out-Null; if ((Cdp 'location.host' 5000) -eq 'appassets.local') { return $true } } catch {}
    Start-Sleep 1
  }
  $false
}

function Get-AppPid { ((Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'pidof', $script:Bundle) 20).Text -split '\s+' | Where-Object { $_ -match '^\d+$' } | Select-Object -First 1) }

function Start-App([string[]]$Extra = @()) {
  (Invoke-Hdc (@('-t', (Get-EmuTarget), 'shell', 'aa', 'start', '-a', 'EntryAbility', '-b', $script:Bundle) + $Extra) 30).Text
}

function Stop-App { (Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'aa', 'force-stop', $script:Bundle) 30).Text }

function Send-Back { Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'uitest', 'uiInput', 'keyEvent', 'Back') 20 | Out-Null }

# Centre of the first visible element matching a CSS selector (and optional exact text / aria-label), CSS px.
function Get-Rect([string]$Selector, [string]$Text = '') {
  $sel = $Selector.Replace("'", "\'")
  $txt = $Text.Replace("'", "\'")
  $js = "(()=>{const t='$txt';const e=[...document.querySelectorAll('$sel')].find(e=>e.offsetParent!==null&&(!t||(e.innerText||'').trim()===t||e.getAttribute('aria-label')===t));if(!e)return 'null';const r=e.getBoundingClientRect();return JSON.stringify({x:r.x+r.width/2,y:r.y+r.height/2})})()"
  $r = Cdp $js
  if ($r -eq 'null' -or -not $r) { return $null }
  $r | ConvertFrom-Json
}

function Tap-Css([double]$X, [double]$Y) { Invoke-UiClick ([int]($X * $script:Dpr)) ([int]($script:WebTop + $Y * $script:Dpr)) }

function Tap-El([string]$Selector, [string]$Text = '') {
  $r = Get-Rect $Selector $Text
  if (-not $r) { throw "no element $Selector '$Text'" }
  Tap-Css $r.x $r.y
}

# Text of the diagnostics panel: opening it with the D chip refreshes it and logs it as one "[DIAG] a || b" hilog
# line (pages/Index.ets refreshDiag); read the newest such line and close the panel again.
function Get-DiagPanel([string]$Out) {
  $d = Get-UiNodes | Where-Object { $_.text -eq 'D' } | Select-Object -First 1
  if (-not $d) { return '' }
  Invoke-UiClick $d.cx $d.cy; Start-Sleep 2
  if ($Out) { Save-EmuShot (Join-Path $Out "diag-$(Get-Date -Format 'HHmmss').png") | Out-Null }
  $x = Get-UiNodes | Where-Object { $_.text -eq '×' } | Select-Object -First 1
  if ($x) { Invoke-UiClick $x.cx $x.cy }
  $line = (Invoke-Hdc @('-t', (Get-EmuTarget), 'shell', 'hilog', '-x') 120).Text -split "`n" | Where-Object { $_ -match '\[DIAG\] JotBrew' } | Select-Object -Last 1
  (($line -replace '^.*\[DIAG\] ', '') -replace ' \|\| ', "`n").Trim()
}

# Read a file through the app's own bridge (shell cannot see the sandbox), as UTF-8 text; '' when missing.
function Read-AppFile([string]$RelToAppData) {
  $p = $RelToAppData.Replace("'", "\'")
  Cdp "window.__TAURI_INTERNALS__.invoke('plugin:fs|read_text_file',{path:'$p',options:{baseDir:14}}).then(b=>new TextDecoder().decode(b)).catch(e=>'ERR '+e)"
}
