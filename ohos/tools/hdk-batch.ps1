# 批量查询华为官方知识 MCP；每条 query 输出前 N 个片段（截断），全量 JSON 存 docs/audit/mcp-cache/。
# 用法: .\tools\hdk-batch.ps1 -Queries @('q1','q2') [-TopK 4] [-Chars 600]
param([Parameter(Mandatory)][string[]]$Queries, [int]$TopK = 4, [int]$Chars = 600)
[Console]::OutputEncoding = [Text.Encoding]::UTF8
foreach ($q in $Queries) {
  "=================== Q: $q"
  $out = & "$PSScriptRoot\hdk-mcp.ps1" search $q -TopK $TopK
  ($out | Out-String) -split "(?=### parent:)" | ForEach-Object {
    $t = $_.Trim(); if ($t.Length -gt $Chars) { $t.Substring(0, $Chars) + ' …' } else { $t }
  }
}
