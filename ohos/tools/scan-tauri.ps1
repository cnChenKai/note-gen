Set-Location C:\Users\yxxck\Workspaces\NoteGen-Harmony\upstream
$files = Get-ChildItem src -Recurse -Include *.ts,*.tsx
$imp = @{}; $cmds = @{}; $n = 0
foreach ($f in $files) {
  $t = Get-Content $f.FullName -Raw -Encoding UTF8
  if ($t -match '@tauri-apps|tauri-plugin') { $n++ }
  foreach ($m in [regex]::Matches($t, "from\s+['""](@tauri-apps/[^'""]+|tauri-plugin[^'""]+)['""]")) { $imp[$m.Groups[1].Value] = 1 + [int]$imp[$m.Groups[1].Value] }
  foreach ($m in [regex]::Matches($t, "invoke(?:<[^>]*>)?\(\s*['""]([a-z_0-9]+)")) { $cmds[$m.Groups[1].Value] = 1 }
}
"files using tauri: $n of $($files.Count)"
$imp.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Value) $($_.Key)" }
"invoke cmds: $($cmds.Count)"
($cmds.Keys | Sort-Object) -join ','
"mobile dirs:"; (Get-ChildItem src\app\mobile -Directory).Name -join ','
"vendor:"; (Get-ChildItem src-tauri\vendor).Name -join ','
