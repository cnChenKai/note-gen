# 读取华为官方文档站正文（站点自身的文档接口），输出纯文本。用于「文档优先」核验，见 AGENTS.md。
# 用法: powershell -NoProfile -File tools\doc-fetch.ps1 -Id napi-introduction [-Catalog harmonyos-guides] [-Max 20000] [-Out file]
# 输出头部含 objectId / 标题 / 更新时间 / 文档版本，可直接抄进代码注释或报告的「依据」。
# 说明: 这是 developer.huawei.com 前端调用的同一个接口，无需登录；若接口变更需改本脚本。 浏览器路径(browser 工具)仍是备选。
param(
  [Parameter(Mandatory)][string]$Id,
  [string]$Catalog = 'auto',
  [string]$Lang = 'cn',
  [int]$Max = 30000,
  [string]$Out = ''
)
$u = 'https://svc-drcn.developer.huawei.com/community/servlet/consumer/cn/documentPortal/getDocumentById'
$cats = if ($Catalog -eq 'auto') { @('harmonyos-guides','doccenter-capabilities','doccenter-deveco-studio','doccenter-submission','doccenter-release-notes','harmonyos-references','doccenter-api-references','app') } else { @($Catalog) }
$json = $null
foreach ($c in $cats) {
  $body = (@{ objectId = $Id; catalogName = $c; language = $Lang } | ConvertTo-Json -Compress)
  $resp = Invoke-WebRequest -Uri $u -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -UseBasicParsing -TimeoutSec 60
  $j = [Text.Encoding]::UTF8.GetString($resp.RawContentStream.ToArray()) | ConvertFrom-Json
  if ($j.code -eq 0) { $json = $j; $Catalog = $c; break }
}
if (-not $json) { Write-Output "ERROR not found (id=$Id, tried: $($cats -join ','))"; exit 1 }
$v = $json.value
$html = if ($v.content -is [string]) { [string]$v.content } else { [string]$v.content.content }
if (-not $html) { $html = [string]$v.docContent }
$t = $html -replace '(?is)<(script|style)[^>]*>.*?</\1>', '' `
  -replace '(?i)<br\s*/?>', "`n" -replace '(?i)</(p|div|li|tr|h[1-6]|pre|table)>', "`n" -replace '(?i)</t[dh]>', "`t" `
  -replace '<[^>]+>', ''
$t = [Net.WebUtility]::HtmlDecode($t) -replace "[ `t]+`n", "`n" -replace "`n{3,}", "`n`n"
$head = "# objectId=$Id catalog=$Catalog title=$($v.title) version=$($v.version) updated=$($v.displayUpdateTime) url=https://developer.huawei.com/consumer/cn/doc/$Catalog/$Id"
$text = $head + "`n" + $t.Trim()
if ($text.Length -gt $Max) { $text = $text.Substring(0, $Max) + "`n...[truncated, total $($t.Length) chars]" }
if ($Out) { [IO.File]::WriteAllText($Out, $text, (New-Object Text.UTF8Encoding $false)) } else { [Console]::OutputEncoding = [Text.Encoding]::UTF8; Write-Output $text }
