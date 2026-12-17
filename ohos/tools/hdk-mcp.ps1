# 华为官方知识 MCP（huawei-dev-knowledge）的 HTTP 直连客户端。
# 同一服务器: https://connect-api.cloud.huawei.com/api/developerknowledge/mcp （公开，无需凭据）。
# 当 agent 工具箱里看不到 huawei-dev-knowledge 工具时用它；结果存 docs/audit/mcp-cache/ 作证据。
# 用法:
#   .\tools\hdk-mcp.ps1 search "HarmonyOS 7 API 版本" [-TopK 5]
#   .\tools\hdk-mcp.ps1 get <parent1> [<parent2> ...]
param(
  [Parameter(Mandatory)][ValidateSet('search','get')][string]$Op,
  [Parameter(Mandatory, ValueFromRemainingArguments)][string[]]$Arg,
  [int]$TopK = 5,
  [switch]$Raw
)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$u = 'https://connect-api.cloud.huawei.com/api/developerknowledge/mcp'
$h = @{ Accept = 'application/json, text/event-stream' }
function Post($obj) {
  $body = [Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json -Depth 10 -Compress))
  $r = Invoke-WebRequest $u -Method Post -ContentType 'application/json; charset=utf-8' -Headers $h -Body $body -TimeoutSec 60
  if ($r.Headers['Mcp-Session-Id']) { $h['Mcp-Session-Id'] = "$($r.Headers['Mcp-Session-Id'])" }
  [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
}
Post @{ jsonrpc='2.0'; id=1; method='initialize'; params=@{ protocolVersion='2025-03-26'; capabilities=@{}; clientInfo=@{ name='notegen-harmony'; version='1' } } } | Out-Null
Post @{ jsonrpc='2.0'; method='notifications/initialized' } | Out-Null
if ($Op -eq 'search') {
  $call = @{ name='searchDocuments'; arguments=@{ SearchDocumentsReq=@{ query=($Arg -join ' '); topK=$TopK } } }
} else {
  $call = @{ name='getDocumentsById'; arguments=@{ GetDocumentsByIdRequest=@{ names=@($Arg) } } }
}
$txt = Post @{ jsonrpc='2.0'; id=2; method='tools/call'; params=$call }
$cache = Join-Path (Split-Path $PSScriptRoot) 'docs\audit\mcp-cache'
New-Item -ItemType Directory -Force $cache | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
[IO.File]::WriteAllText((Join-Path $cache "$Op-$stamp.json"), $txt, [Text.UTF8Encoding]::new($false))
if ($Raw) { $txt; return }
$j = $txt | ConvertFrom-Json
$res = $j.result
$data = if ($res.structuredContent) { $res.structuredContent } else { $res.content[0].text | ConvertFrom-Json }
foreach ($d in $data.resultList) {
  if ($Op -eq 'search') { "### parent: $($d.parent)`n$($d.content)`n" }
  else { "### $($d.title)`nuri: $($d.uri)`nname: $($d.name)`n$($d.content)`n" }
}
"(cache: docs/audit/mcp-cache/$Op-$stamp.json)"
