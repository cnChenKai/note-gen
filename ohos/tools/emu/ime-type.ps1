# V-12 冒烟: 在已弹出的小艺输入法 26 键（中文）上按字母键打拼音，再点候选条第 1 个词。
#   .\tools\emu\ime-type.ps1 -Pinyin nihao [-Pick]      # -Pick: 点第 1 个候选上屏
# shortcut: key positions are fixed pixels for the default jb_phone_26 instance (1280x2832, 小艺输入法 26 键经典布局,
# measured from a screenshot on 2026-12-17); the keyboard window is not in uitest dumpLayout. Re-measure if the
# instance screen or keyboard layout changes.
# 依据: uitest uiInput click（uitest-guidelines, API 26.0.0）。
param([Parameter(Mandatory)][string]$Pinyin, [switch]$Pick, [int]$DelayMs = 250)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\emu-env.ps1"
$s = 1280 / 904   # screenshot px (904 wide view) -> device px
$rows = @(
  @{ y = 1405; keys = 'qwertyuiop'; x = @(56, 144, 231, 319, 407, 495, 583, 671, 759, 847) },
  @{ y = 1550; keys = 'asdfghjkl'; x = @(100, 188, 276, 364, 452, 540, 628, 714, 802) },
  @{ y = 1690; keys = 'zxcvbnm'; x = @(188, 276, 364, 452, 540, 628, 716) }
)
$pos = @{}
foreach ($r in $rows) { for ($i = 0; $i -lt $r.keys.Length; $i++) { $pos["$($r.keys[$i])"] = @([int]($r.x[$i] * $s), [int]($r.y * $s)) } }
$pos[' '] = @([int](452 * $s), [int](1820 * $s))
# M1: '#' = the 中/英 switch key, '<' = backspace (same screenshot scale, measured 2026-12-17 evening).
$pos['#'] = @([int](198 * $s), [int](1820 * $s))
$pos['<'] = @([int](833 * $s), [int](1690 * $s))
foreach ($ch in $Pinyin.ToLower().ToCharArray()) {
  $p = $pos["$ch"]
  if (-not $p) { throw "no key for '$ch'" }
  Invoke-UiClick $p[0] $p[1]
  Start-Sleep -Milliseconds $DelayMs
}
if ($Pick) {
  Start-Sleep -Milliseconds 500
  Invoke-UiClick ([int](65 * $s)) ([int](1287 * $s))   # first candidate, left end of the candidate bar
}
