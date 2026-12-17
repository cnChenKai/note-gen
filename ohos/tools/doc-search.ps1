# 在华为官方文档目录树（harmonyos-guides）里按标题关键词找 objectId，再用 doc-fetch.ps1 读正文。
# 用法: powershell -NoProfile -File tools\doc-search.ps1 -Query "离线" [-Refresh] [-Catalog harmonyos-guides]
# 目录树缓存在 docs\audit\docs-cache\catalog-<catalog>.json（约 1.2MB）。
param([Parameter(Mandatory)][string]$Query, [string]$Out = "", [string]$Catalog = 'harmonyos-guides', [switch]$Refresh, [switch]$PathMatch)
$root = Resolve-Path "$PSScriptRoot\.."
$cache = "$root\docs\audit\docs-cache\catalog-$Catalog.json"
if ($Refresh -or -not (Test-Path $cache)) {
  $u = 'https://svc-drcn.developer.huawei.com/community/servlet/consumer/cn/documentPortal/getCatalogTree'
  $r = Invoke-WebRequest -Uri $u -Method Post -ContentType 'application/json' -Body (@{ catalogName = $Catalog; language = 'cn' } | ConvertTo-Json -Compress) -UseBasicParsing
  New-Item -ItemType Directory -Force (Split-Path $cache) | Out-Null
  [IO.File]::WriteAllBytes($cache, $r.RawContentStream.ToArray())
}
$j = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes($cache)) | ConvertFrom-Json
$hits = New-Object System.Collections.ArrayList
function Walk($n, $path) {
  $p = if ($path) { "$path > $($n.nodeName)" } else { $n.nodeName }
  if ($n.nodeName -like "*$Query*" -or ($PathMatch -and $p -like "*$Query*") -or ($n.relateDocument -and "$($n.relateDocument)" -like "*$Query*")) {
    [void]$hits.Add("$p  => $($n.relateDocument)")
  }
  foreach ($c in @($n.children)) { if ($c) { Walk $c $p } }
}
foreach ($t in $j.value.catalogTreeList) { Walk $t '' }
$res = $hits | Select-Object -First 80
if ($Out) { [IO.File]::WriteAllText($Out, ($res -join "`n"), (New-Object Text.UTF8Encoding $false)) } else { $res }
