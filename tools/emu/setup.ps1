# 下载镜像并创建模拟器实例（已存在就跳过）。用法:
#   .\tools\emu\setup.ps1                                   # 手机，HarmonyOS 7.0.0(26.0.0)，实例名 jb_phone_26
#   .\tools\emu\setup.ps1 -DeviceType tablet -Name jb_tablet_26
# 命令与参数: 「通过命令行使用模拟器」查询/下载镜像、创建模拟器（-imageList/-install/-create），API 26.0.0。
# 第一次使用要同意两份协议（HarmonyOS 软件许可与服务协议、HarmonyOS SDK 许可协议），协议原文在
# command-line-tools\emulator\agreement\。2026-12-17 已按用户授权用 `Emulator -license accept` 接受，记录见 docs/STATUS.md。
param(
  [string]$DeviceType = 'phone',
  [string]$OsVersion = 'HarmonyOS 7.0.0(26.0.0)',   # 项目基线 API 26.0.0（AGENTS.md）
  [string]$Name = '',
  [int]$MemoryGB = 4,                               # 文档默认 4G，可选 2-32
  [int]$StorageGB = 8,                              # 26.0.0 起可选 2-100
  [int]$DownloadTimeoutSec = 3600,
  [string]$Proxy = ''                               # e.g. http://127.0.0.1:10808 if the direct download stalls
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
if ($Proxy) { $EmuProxy = $Proxy }
if (-not $Name) { $Name = "jb_$($DeviceType.ToLower())_26" }
$proxyArgs = if ($EmuProxy) { @('-http_proxy', $EmuProxy) } else { @() }

$list = Invoke-Emu (@('-imageList', '-deviceType', $DeviceType) + $proxyArgs) 120
$images = @($list.Text.Substring([Math]::Max(0, $list.Text.IndexOf('['))) | ConvertFrom-Json)
$img = $images | Where-Object { $_.osVersion -eq $OsVersion } | Select-Object -First 1
if (-not $img) { throw "no image '$OsVersion' for $DeviceType; available: $(($images | ForEach-Object osVersion) -join ', ')" }
# downloaded=true refers to the tool's default image root; ours is separate, so read the downloaded image's
# sdk-pkg.json (system-image\<HarmonyOS-x>\<type>_all_x86\sdk-pkg.json, data.version = SoftWareVersion).
$haveLocal = @(Get-ChildItem "$EmuImageRoot\system-image" -Recurse -Filter sdk-pkg.json -ErrorAction SilentlyContinue | Where-Object {
  $_.Directory.Name -like "$($DeviceType.ToLower())_*" -and (Get-Content $_.FullName -Raw | ConvertFrom-Json).data.version -eq $img.SoftWareVersion }).Count -gt 0
if (-not $haveLocal) {
  $log = Join-Path $EmuLogDir "install-$DeviceType-$($img.SoftWareVersion).log"
  "downloading $DeviceType $OsVersion ($($img.SoftWareVersion)) -> $EmuImageRoot (log $log)"
  $installArgs = @('-install', '-deviceType', $DeviceType, '-osVersion', $OsVersion, '-imageRoot', $EmuImageRoot, '-force') + $proxyArgs
  $p = Start-Process $EmuExe -ArgumentList (($installArgs | ForEach-Object { Format-EmuArg $_ }) -join ' ') -NoNewWindow -PassThru -RedirectStandardInput $script:EmuEmptyIn -RedirectStandardOutput $log -RedirectStandardError "$log.err"
  if (-not $p.WaitForExit($DownloadTimeoutSec * 1000)) { $p.Kill(); throw "download timeout; partial log: $log" }
  Get-Content $log -Tail 3 -Encoding utf8
}

$have = Get-EmuInstances | Where-Object { $_.name -eq $Name }
if ($have) { "instance $Name exists"; return }
$r = Invoke-Emu @('-create', $Name, '-deviceType', $DeviceType, '-osVersion', $OsVersion, '-instancePath', $EmuInstancePath,
  '-imageRoot', $EmuImageRoot, '-memory', "$MemoryGB", '-storage', "$StorageGB") 300
$r.Text
if ($r.Code -ne 0) { throw "create failed ($($r.Code))" }
