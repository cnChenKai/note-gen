# 把 brand.json 写入工程。换名/换包名只改 brand.json 再运行本脚本。
# 依据（huawei-dev-knowledge MCP, API 26.0.0；整篇存于 docs/audit/mcp-docs/）:
#   「app.json5配置文件」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-configuration-file
#     bundleName：点号分隔且至少三段；每段只含字母/数字/下划线；首段字母开头，其余段字母或数字开头；
#     每段以字母或数字结尾；无连续点号；7~128 字节；推荐反域名。
#     label：字符串资源索引（支持多语言），不超过 63 字节。
#   「配置应用图标和名称」配置优先级 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/layered-image
#     桌面名称取入口 UIAbility 的 label，未设才用 app.json5 的 label；设置/通知处用 app.json5 的 label。
#     两处都指向同一个 $string:app_name，名称才一致。
#   「资源分类与访问」 https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/resource-categories-and-access
#     base 为默认资源目录（没有限定词目录匹配时使用）；zh_CN 为"语言_国家或地区"限定词目录。
#     所以 base 放英文（其它语言的设备显示英文），zh_CN 放中文；en_US 显式再放一份英文。
# 注意：AppGallery Connect 里建好应用后包名不能再改。
$root = Resolve-Path "$PSScriptRoot\.."
$b = Get-Content "$root\brand.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$seg = '[A-Za-z0-9](?:[A-Za-z0-9_]*[A-Za-z0-9])?'
$len = [Text.Encoding]::UTF8.GetByteCount($b.bundleName)
if ($b.bundleName -cnotmatch "^[A-Za-z](?:[A-Za-z0-9_]*[A-Za-z0-9])?(?:\.$seg){2,}$" -or $len -lt 7 -or $len -gt 128) {
  throw "brand.json bundleName '$($b.bundleName)' 不符合 app.json5 命名规则（见脚本头注释）"
}
foreach ($n in @($b.appNameZh, $b.appNameEn)) {
  if (-not $n -or [Text.Encoding]::UTF8.GetByteCount($n) -gt 63) { throw "应用名 '$n' 为空或超过 63 字节（app.json5 label 规则）" }
}
$enc = New-Object Text.UTF8Encoding $false
$app = @{ app = [ordered]@{ bundleName = $b.bundleName; vendor = $b.vendor; versionCode = $b.versionCode; versionName = $b.versionName; icon = '$media:app_icon'; label = '$string:app_name' } } | ConvertTo-Json -Depth 5
[IO.File]::WriteAllText("$root\harmony\AppScope\app.json5", $app, $enc)
function S($v) { (@{ string = @([ordered]@{ name = 'app_name'; value = $v }) } | ConvertTo-Json -Depth 5) }

# 原型、探针、V-19 对照工程用同一包名（同一套签名文件能签所有包）与同一应用名。
# 探针的 app.json5 只替换 bundleName / vendor 的值，其余不动；AppScope 下的 app_name 三份资源整份写入。
$name = $b.bundleName
foreach ($p in @("$root\harmony", "$root\probes\v03-napi", "$root\probes\arkweb", "$root\probes\v19-tauri-ohos\src-tauri\gen\ohos")) {
  if (-not (Test-Path "$p\AppScope\app.json5")) { continue }
  if ($p -ne "$root\harmony") {
    $f = "$p\AppScope\app.json5"
    $t = [IO.File]::ReadAllText($f) -replace '("bundleName"\s*:\s*")[^"]*(")', "`${1}$name`${2}" -replace '("vendor"\s*:\s*")[^"]*(")', "`${1}$($b.vendor)`${2}"
    [IO.File]::WriteAllText($f, $t, $enc)
  }
  foreach ($d in @(@('base', $b.appNameEn), @('zh_CN', $b.appNameZh), @('en_US', $b.appNameEn))) {
    $dir = "$p\AppScope\resources\$($d[0])\element"; New-Item -ItemType Directory -Force $dir | Out-Null
    [IO.File]::WriteAllText("$dir\string.json", (S $d[1]), $enc)
  }
  "  bundleName + app_name -> $p"
}
# V-19 demo 的入口 UIAbility 原来指向 $string:EntryAbility_label（值 "label"），改指 app_name，让桌面名与应用名一致。
$dm = "$root\probes\v19-tauri-ohos\src-tauri\gen\ohos\entry\src\main\module.json5"
if (Test-Path $dm) {
  $t = [IO.File]::ReadAllText($dm).Replace('"label": "$string:EntryAbility_label"', '"label": "$string:app_name"')
  [IO.File]::WriteAllText($dm, $t, $enc)
}
$tc = "$root\probes\v19-tauri-ohos\src-tauri\tauri.conf.json"
if (Test-Path $tc) {
  $t = [IO.File]::ReadAllText($tc) -replace '("identifier"\s*:\s*")[^"]*(")', "`${1}$name`${2}"
  [IO.File]::WriteAllText($tc, $t, $enc); "  identifier -> $tc"
}
"brand applied: $name / $($b.appNameZh) / $($b.appNameEn)"
