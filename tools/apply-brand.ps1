# 把 brand.json 写入工程。换名/换包名只改 brand.json 再运行本脚本。
# 依据: app.json5 字段 bundleName/label/versionCode https://developer.huawei.com/consumer/cn/doc/doccenter-deveco-studio/ide-hvigor-build-profile-app (build-profile) 与应用配置文件 app.json5; 资源 zh_CN/en_US 限定词目录。 API 26.0.0 -- UNVERIFIED: app.json5 字段表未逐条核对，换名前需对照文档。
$root = Resolve-Path "$PSScriptRoot\.."
$b = Get-Content "$root\brand.json" -Raw -Encoding UTF8 | ConvertFrom-Json
$app = @{ app = [ordered]@{ bundleName = $b.bundleName; vendor = $b.vendor; versionCode = $b.versionCode; versionName = $b.versionName; icon = '$media:app_icon'; label = '$string:app_name' } } | ConvertTo-Json -Depth 5
$enc = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$root\harmony\AppScope\app.json5", $app, $enc)
function S($v) { (@{ string = @(@{ name = 'app_name'; value = $v }) } | ConvertTo-Json -Depth 5) }
foreach ($d in @(@('base', $b.appNameEn), @('zh_CN', $b.appNameZh), @('en_US', $b.appNameEn))) {
  $dir = "$root\harmony\AppScope\resources\$($d[0])\element"; New-Item -ItemType Directory -Force $dir | Out-Null
  [IO.File]::WriteAllText("$dir\string.json", (S $d[1]), $enc)
}
$mod = Get-Content "$root\harmony\entry\src\main\resources\base\element\string.json" -Raw
"brand applied: $($b.bundleName)"