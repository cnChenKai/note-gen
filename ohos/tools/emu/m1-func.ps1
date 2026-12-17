# M1 functional check on the emulator (PLAN §8 done criteria), from a fresh install of a diagnostics build:
#   start -> home; new note "测试" via the soft keyboard; type Chinese + English; system Back closes the editor;
#   a settings sub-page (theme -> dark) and Back stays in the app; Back on a tab root sends the app to the
#   background; force-stop + cold start -> note, its text and the setting are still there; diagnostics panel:
#   external requests, unimplemented commands; crash scan of hilog; cold-start times.
#   .\tools\emu\m1-func.ps1 -Hap <unsigned diag hap> [-Out docs\audit\emu\m1-func] [-ColdStarts 5]
param([Parameter(Mandatory)][string]$Hap, [string]$Out = '', [int]$ColdStarts = 5)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\m1-lib.ps1"
$root = Split-Path (Split-Path $PSScriptRoot)
if (-not $Out) { $Out = Join-Path $root "docs\audit\emu\m1-func\$(Get-Date -Format 'yyyyMMdd-HHmm')" }
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$t = Get-EmuTarget
$res = [ordered]@{ hap = (Resolve-Path $Hap).Path; started = (Get-Date -Format o); checks = [ordered]@{} }
function Check([string]$Name, [bool]$Ok, $Detail) {
  $res.checks[$Name] = [ordered]@{ ok = $Ok; detail = $Detail }
  Write-Host ("{0,-30} {1}  {2}" -f $Name, ($(if ($Ok) { 'PASS' } else { 'FAIL' })), ($Detail | ConvertTo-Json -Compress -Depth 5))
}
# The IME keeps its 中/英 state between runs. Type one 'a' into the focused field: in English mode it lands in
# the field at once, in Chinese mode it only composes. Remove it and leave the IME in Chinese mode.
function Ensure-Chinese([string]$ValueJs) {
  & "$PSScriptRoot\ime-type.ps1" -Pinyin 'a'; Start-Sleep -Milliseconds 800
  $v = Cdp $ValueJs
  & "$PSScriptRoot\ime-type.ps1" -Pinyin '<'; Start-Sleep -Milliseconds 500
  if ($v -match 'a$') { & "$PSScriptRoot\ime-type.ps1" -Pinyin '#'; Start-Sleep -Milliseconds 500 }
}
$editorOpen = "[...document.querySelectorAll('[contenteditable=true]')].some(e=>e.offsetParent!==null)"
function Shot([string]$Name) { Save-EmuShot (Join-Path $Out "$Name.png") | Out-Null }
function Wait-Home { Wait-Cdp "!!document.querySelector('main.mobile-app-main')" 60 }
$visibleHeader = "JSON.stringify([...document.querySelectorAll('#mobile-writing header.mobile-page-header')].filter(h=>h.offsetParent!==null).map(h=>h.innerText.trim().split('\n')[0]))"

# 1. fresh install and first start
# Bigger log buffer (emulator max 16M; default 256K rotates the app's lines out within seconds), no flow control.
foreach ($a in @(@('-G', '16M'), @('-Q', 'pidoff'), @('-Q', 'domainoff'), @('-r'))) { Invoke-Hdc (@('-t', $t, 'shell', 'hilog') + $a) 20 | Out-Null }
(Invoke-Hdc @('-t', $t, 'uninstall', $Bundle) 60) | Out-Null
$inst = (Invoke-Hdc @('-t', $t, 'install', '-r', $res.hap) 180).Text
Check 'install' ($inst -match 'successfully') $inst.Trim()
Start-App | Out-Null
$ok = (Connect-DevTools 40) -and (Wait-Home)
Check 'first start reaches home' $ok (Cdp 'location.pathname')
Wait-Cdp '(window.__OHOS__&&window.__OHOS__.coldStartMs>0)?"y":"n"' 20 'y' | Out-Null
$firstMs = Cdp 'window.__OHOS__.coldStartMs'
Shot '01-home'

# 2. new note with the soft keyboard (小艺输入法 pinyin)
Tap-El 'button' '写作'; Start-Sleep 2
Tap-El 'button' '新建笔记'; Start-Sleep 2
Tap-El "input[placeholder='示例.md']"; Start-Sleep 1
Ensure-Chinese "document.querySelector('input[placeholder=\'示例.md\']').value"
& "$PSScriptRoot\ime-type.ps1" -Pinyin ceshi -Pick; Start-Sleep 1
$name = Cdp "document.querySelector('input[placeholder=\'示例.md\']').value"
Check 'note name typed (IME)' ($name -eq '测试') $name
Shot '02-name'
Start-Sleep 1
Tap-El '[role=dialog] button' '创建'
$ok = Wait-Cdp $editorOpen 15
Check 'editor opens' $ok (Cdp $visibleHeader)
Tap-El '[contenteditable=true]'; Start-Sleep 2
& "$PSScriptRoot\ime-type.ps1" -Pinyin nihaoshijie -Pick; Start-Sleep 1
& "$PSScriptRoot\ime-type.ps1" -Pinyin '#hello world'; Start-Sleep 1
& "$PSScriptRoot\ime-type.ps1" -Pinyin '#'   # back to Chinese for the next run
$text = Cdp "[...document.querySelectorAll('[contenteditable=true]')].find(e=>e.offsetParent!==null).innerText.trim()"
Check 'typed Chinese + English' ($text -eq '你好世界hello world') $text
Shot '03-typed'
Start-Sleep 3   # editor autosave

# 3. Back: closes the keyboard, then the editor (not the app)
$steps = @()
for ($i = 0; $i -lt 3; $i++) {
  Send-Back; Start-Sleep 2
  $h = Cdp $visibleHeader
  $v = Cdp 'document.visibilityState'
  $e = Cdp $editorOpen
  $steps += "$v editor=$e $h"
  if ($e -ne 'true') { break }
}
Check 'Back closes editor, app stays' (((Cdp $editorOpen) -eq 'false') -and ((Cdp 'document.visibilityState') -eq 'visible')) $steps
Shot '04-after-back'
$saved = Read-AppFile 'article/测试.md'
Check 'note saved on disk' ($saved.Trim() -eq '你好世界hello world') $saved

# 4. settings sub-page: theme -> dark, Back stays in the app
Tap-El 'button' '我的'; Start-Sleep 2
Cdp "[...document.querySelectorAll('button,a')].find(e=>(e.innerText||'').trim().startsWith('常规设置')).scrollIntoView({block:'center'})" | Out-Null
Start-Sleep 1
$r = Cdp "(()=>{const e=[...document.querySelectorAll('button,a')].find(e=>(e.innerText||'').trim().startsWith('常规设置'));const r=e.getBoundingClientRect();return JSON.stringify({x:r.x+r.width/2,y:r.y+r.height/2})})()" | ConvertFrom-Json
Tap-Css $r.x $r.y; Start-Sleep 2
$sub = Cdp 'location.pathname'
Cdp "[...document.querySelectorAll('button')].find(e=>(e.innerText||'').trim()==='暗色').scrollIntoView({block:'center'})" | Out-Null
Start-Sleep 1
Tap-El 'button' '暗色'; Start-Sleep 2
$dark = Cdp "document.documentElement.classList.contains('dark')"
Check 'setting changed (dark theme)' ($dark -eq 'true') $sub
Shot '05-dark'
Send-Back; Start-Sleep 2
$after = Cdp "location.pathname + ' ' + document.visibilityState"
Check 'Back on sub-page stays in app' ($after -match 'visible$' -and $after -notmatch '/setting/pages/') $after

# 5. Back on a tab root -> background (system default), then return
# The 我的 sheet that led to the settings page is still open: the first Back closes it (Escape), the next one
# leaves the app.
$steps = @()
for ($i = 0; $i -lt 3; $i++) {
  Send-Back; Start-Sleep 2
  $vis = Cdp 'document.visibilityState'
  $steps += "$vis $(Cdp "document.querySelectorAll('[role=dialog][data-state=open]').length") dialog(s)"
  if ($vis -eq 'hidden') { break }
}
Check 'Back on tab root -> background' ($vis -eq 'hidden') $steps
Start-App | Out-Null; Start-Sleep 2
Check 'resume from background' ((Cdp 'document.visibilityState') -eq 'visible') (Cdp 'location.pathname')

# 6. diagnostics: external requests and commands without a host implementation
$panel = Get-DiagPanel $Out
$panel | Set-Content (Join-Path $Out 'diag-panel-1.txt') -Encoding utf8
$allowed = if ($panel -match 'http allowed (\d+)') { [int]$Matches[1] } else { -1 }
Check '0 external requests' ($allowed -eq 0) (($panel -split "`n") | Where-Object { $_ -match 'blocked|allowed|not implemented' })

# 7. force-stop + cold start: note, text and setting survive
Stop-App | Out-Null; Start-Sleep 2
Start-App | Out-Null
$ok = (Connect-DevTools 40) -and (Wait-Home)
Start-Sleep 2
$path = Cdp 'location.pathname'
$dark = Cdp "document.documentElement.classList.contains('dark')"
$list = Cdp "document.querySelector('#mobile-writing') ? document.querySelector('#mobile-writing').innerText.slice(0,200) : ''"
$saved = Read-AppFile 'article/测试.md'
Check 'after restart: home' $ok $path
Check 'after restart: note + text' (($list -match '测试\.md') -and ($saved.Trim() -eq '你好世界hello world')) @($list, $saved)
Check 'after restart: setting kept' ($dark -eq 'true') $dark
Shot '06-after-restart'

# 8. cold starts (force-stop -> aa start -> mobile shell rendered), read from the diagnostics panel
# Value = EntryAbility.onCreate -> the frontend's mobile shell rendered (HostCommands 'ohos:perf|home'), kept by the
# shim as __OHOS__.coldStartMs.
$times = @()
for ($i = 0; $i -lt $ColdStarts; $i++) {
  Stop-App | Out-Null; Start-Sleep 3
  Start-App | Out-Null; Start-Sleep 6
  if ((Connect-DevTools 60) -and (Wait-Cdp '(window.__OHOS__&&window.__OHOS__.coldStartMs>0)?"y":"n"' 30 'y')) {
    $times += [int](Cdp 'window.__OHOS__.coldStartMs')
  }
}
$res.coldStartFirstInstallMs = $firstMs
$sorted = $times | Sort-Object
Check 'cold start to home (ms)' ($times.Count -eq $ColdStarts) ([ordered]@{ runs = $times; median = $(if ($sorted) { $sorted[[int][Math]::Floor($sorted.Count / 2)] } else { $null }); firstInstall = $res.coldStartFirstInstallMs })
& "$PSScriptRoot\mem.ps1" | Out-String | Set-Content (Join-Path $Out 'mem.txt') -Encoding utf8

# 9. crash scan
$log = (Invoke-Hdc @('-t', $t, 'shell', 'hilog', '-x') 120).Text
# Keep the app's own lines only (the full buffer is ~13 MB of system logs).
($log -split "`n" | Where-Object { $_ -match '\[jotbrew\]|\[bridge\]|\[DIAG\]|\[KILLTEST\]|\[store\]|ARKWEB-CONSOLE' }) | Set-Content (Join-Path $Out 'hilog-app.txt') -Encoding utf8
$crash = $log -split "`n" | Where-Object { $_ -match 'jotbrew' -and $_ -match 'CppCrash|JsCrash|JS_ERROR|APP_FREEZE|AppFreeze|Signal:SIG|render process exited' }
Check 'no crash in hilog' ($crash.Count -eq 0) @($crash | Select-Object -First 5)
$missing = ($log -split "`n" | Where-Object { $_ -match '\[bridge\] not implemented: (.+)$' } | ForEach-Object { ($_ -replace '.*not implemented: ', '').Trim() } | Sort-Object -Unique)
$res.notImplemented = @($missing)

$res.finished = (Get-Date -Format o)
$res.passed = @($res.checks.Values | Where-Object { -not $_.ok }).Count -eq 0
$res | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $Out 'result.json') -Encoding utf8
"RESULT $(if ($res.passed) { 'ALL PASS' } else { 'FAILED' }) -> $Out"

