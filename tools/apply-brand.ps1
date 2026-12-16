# 把 brand.json 写入工程。换名/换包名只改 brand.json 再运行本脚本。
# 依据: 「app.json5配置文件」bundleName 命名规则 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-configuration-file
#   (huawei-dev-knowledge MCP, API 26.0.0)：点号分隔且至少三段；每段只含字母/数字/下划线；首段字母开头，
#   其余段字母或数字开头；每段以字母或数字结尾；无连续点号；7~128 字节；推荐反域名。
# 注意：AppGallery Connect 里建好应用后包名不能再改，正式包名定下后再申请证书与 Profile。
$root = Resolve-Path "$PSScriptRoot\.."
$b = Get-Content "$root\brand.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$seg = '[A-Za-z0-9](?:[A-Za-z0-9_]*[A-Za-z0-9])?'
$len = [Text.Encoding]::UTF8.GetByteCount($b.bundleName)
if ($b.bundleName -cnotmatch "^[A-Za-z](?:[A-Za-z0-9_]*[A-Za-z0-9])?(?:\.$seg){2,}$" -or $len -lt 7 -or $len -gt 128) {
  throw "brand.json bundleName '$($b.bundleName)' 不符合 app.json5 命名规则（见脚本头注释）"
}
$app = @{ app = [ordered]@{ bundleName = $b.bundleName; vendor = $b.vendor; versionCode = $b.versionCode; versionName = $b.versionName; icon = '$media:app_icon'; label = '$string:app_name' } } | ConvertTo-Json -Depth 5
$enc = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$root\harmony\AppScope\app.json5", $app, $enc)
function S($v) { (@{ string = @([ordered]@{ name = 'app_name'; value = $v }) } | ConvertTo-Json -Depth 5) }
foreach ($d in @(@('base', $b.appNameEn), @('zh_CN', $b.appNameZh), @('en_US', $b.appNameEn))) {
  $dir = "$root\harmony\AppScope\resources\$($d[0])\element"; New-Item -ItemType Directory -Force $dir | Out-Null
  [IO.File]::WriteAllText("$dir\string.json", (S $d[1]), $enc)
}
$mod = Get-Content "$root\harmony\entry\src\main\resources\base\element\string.json" -Raw

# 探针与 V-19 对照工程也用同一包名（同一套签名文件能签所有包）。只替换 bundleName / identifier 的值，其余不动。
$name = $b.bundleName
foreach ($f in @("$root\probes\v03-napi\AppScope\app.json5", "$root\probes\arkweb\AppScope\app.json5",
                 "$root\probes\v19-tauri-ohos\src-tauri\gen\ohos\AppScope\app.json5")) {
  if (Test-Path $f) {
    $t = [IO.File]::ReadAllText($f) -replace '("bundleName"\s*:\s*")[^"]*(")', "`${1}$name`${2}"
    [IO.File]::WriteAllText($f, $t, $enc); "  bundleName -> $f"
  }
}
$tc = "$root\probes\v19-tauri-ohos\src-tauri\tauri.conf.json"
if (Test-Path $tc) {
  $t = [IO.File]::ReadAllText($tc) -replace '("identifier"\s*:\s*")[^"]*(")', "`${1}$name`${2}"
  [IO.File]::WriteAllText($tc, $t, $enc); "  identifier -> $tc"
}
"brand applied: $name"
