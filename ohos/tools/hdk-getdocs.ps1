# 用华为官方知识 MCP 取整篇文档，存为 docs/audit/mcp-docs/<末段ID>.md（头部写 uri 与取得时间）。
# 用法: .\tools\hdk-getdocs.ps1 harmonyos-guides/web-scheme-handler harmonyos-references/xxx ...
#   参数可写完整 parent（alliance/document/cn/...）或省略前缀 alliance/document/cn/。
param([Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Ids)
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$dir = Join-Path (Split-Path $PSScriptRoot) 'docs\audit\mcp-docs'
New-Item -ItemType Directory -Force $dir | Out-Null
$names = @($Ids | ForEach-Object { if ($_ -like 'alliance/*') { $_ } else { "alliance/document/cn/$_" } })
for ($i = 0; $i -lt $names.Count; $i += 10) {
  $chunk = $names[$i..([Math]::Min($i + 9, $names.Count - 1))]
  $txt = & "$PSScriptRoot\hdk-mcp.ps1" -Op get -Arg $chunk -Raw
  $j = ($txt | Out-String) | ConvertFrom-Json
  $res = $j.result
  $data = if ($res.structuredContent) { $res.structuredContent } else { $res.content[0].text | ConvertFrom-Json }
  foreach ($d in $data.resultList) {
    $id = ($d.name -split '/')[-1]
    $f = Join-Path $dir "$id.md"
    $head = "<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: $($d.name); uri: $($d.uri); fetched: $(Get-Date -Format o) -->`n# $($d.title)`n`n"
    [IO.File]::WriteAllText($f, $head + $d.content, [Text.UTF8Encoding]::new($false))
    "{0,8} chars  {1}  ({2})" -f $d.content.Length, $id, $d.uri
  }
  $got = @($data.resultList | ForEach-Object { $_.name })
  $chunk | Where-Object { $got -notcontains $_ } | ForEach-Object { "MISSING  $_" }
}
