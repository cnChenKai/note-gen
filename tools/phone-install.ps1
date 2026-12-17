# 用户自己的手机（USB 连电脑、已开「USB调试」）：读 UDID，或装上调试签名的 HAP 并启动。
#   .\tools\phone-install.ps1 -Udid                         # 显示这台手机的 UDID（登记设备时要填）
#   .\tools\phone-install.ps1 -Hap <调试签名的 .hap>        # 安装并启动
# 依据（API 26.0.0）: 注册调试设备 / UDID 获取方法 `hdc shell bm get --udid`（agc-help-add-device）；
#   开发者选项与 USB 调试、`hdc list targets`（web-debugging-with-devtools、hdc）；
#   hdc install、aa start -a -b（hdc、aa-tool）。模拟器要先关（agc-help-add-device：同时连模拟器和真机会报错）。
param([switch]$Udid, [string]$Hap = '', [string]$Bundle = 'com.mubibai.jotbrew')
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu\emu-env.ps1"
$targets = @((Invoke-Hdc @('list', 'targets') 30).Text -split "`n" | ForEach-Object { $_.Trim() } |
  Where-Object { $_ -and $_ -notmatch '^\[Empty\]' -and $_ -notmatch '^127\.0\.0\.1' })
if ($targets.Count -eq 0) { throw '没找到手机：确认数据线已连上、手机上点了「允许 USB 调试」、模拟器已关' }
if ($targets.Count -gt 1) { throw "连着不止一台设备：$($targets -join ', ')，只留你的手机" }
$t = $targets[0]
if ($Udid) {
  $u = ((Invoke-Hdc @('-t', $t, 'shell', 'bm', 'get', '--udid') 30).Text -split "`n" | Where-Object { $_ -match '^[0-9A-Za-z]{64}$' } | Select-Object -First 1)
  if (-not $u) { throw '没读到 UDID' }
  "UDID: $u"
  return
}
if (-not $Hap) { throw '用 -Hap 给出调试签名的包，或用 -Udid 只读 UDID' }
$r = (Invoke-Hdc @('-t', $t, 'install', '-r', (Resolve-Path $Hap).Path) 180).Text
$r
if ($r -notmatch 'successfully') { throw '安装失败（见上面的输出）' }
(Invoke-Hdc @('-t', $t, 'shell', 'aa', 'start', '-a', 'EntryAbility', '-b', $Bundle) 30).Text
