# 用 .signing\ 里的密钥库、发布证书(.cer)、发布 Profile(.p7b) 给 HAP 签名。
# 依据: 「搭建流水线」中 hap-sign-tool sign-app 写法
#   https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hmos-command-line-building-app (API 26.0.0)
# 云调试只接受 release 签名的包（「云调试 FAQ」：不支持上传 debug 版本应用包）
#   https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-clouddebug-faq-0000001058073610
# 用法: .\tools\sign-hap.ps1 -InFile <unsigned.hap> [-OutFile <signed.hap>]
param([Parameter(Mandatory)][string]$InFile, [string]$OutFile, [string]$Alias = 'noteharmony')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dir = Join-Path $root '.signing'
$p12 = Join-Path $dir "$Alias.p12"
$cer = Get-ChildItem $dir -Filter *.cer | Select-Object -First 1
$p7b = Get-ChildItem $dir -Filter *.p7b | Select-Object -First 1
foreach ($x in @($p12, $cer, $p7b)) { if (-not $x -or -not (Test-Path $x)) { throw "缺签名文件，见 docs\SIGNING-STEPS.md（需要 $Alias.p12、*.cer、*.p7b）" } }
if (-not $OutFile) { $OutFile = $InFile -replace 'unsigned', 'signed' }
$sec = Get-Content (Join-Path $dir 'keystore.pwd') | ConvertTo-SecureString
$pw = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
. "$PSScriptRoot\env.ps1"
$jar = "$env:DEVECO_SDK_HOME\default\openharmony\toolchains\lib\hap-sign-tool.jar"
java -jar $jar sign-app -mode localSign -keystoreFile $p12 -keystorePwd $pw -keyAlias $Alias -keyPwd $pw -signAlg SHA256withECDSA -profileFile $p7b.FullName -appCertFile $cer.FullName -inFile $InFile -outFile $OutFile
$code = $LASTEXITCODE; $pw = $null
if ($code -ne 0) { throw "sign-app 失败 ($code)" }
"signed: $OutFile"
