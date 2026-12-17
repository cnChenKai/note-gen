# 用 .signing\ 里的密钥库、证书(.cer)、Profile(.p7b) 给 HAP 签名。
# 依据: 「搭建流水线」中 hap-sign-tool sign-app 写法
#   https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hmos-command-line-building-app (API 26.0.0)
# 云调试只接受 release 签名的包（云调试 FAQ「当前不支持上传debug版本的应用包」）
#   https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-clouddebug-faq-0000001058073610
# 用户自己的手机要「调试证书 + 调试 Profile（登记了这台手机的 UDID）」签的包（agc-help-add-debugprofile）：
#   这两份放 .signing\debug\，用 -Kind debug。密钥库和口令与发布签名共用（同一个 .csr 申请的证书）。
# 用法: .\tools\sign-hap.ps1 -InFile <unsigned.hap> [-OutFile <signed.hap>] [-Kind release|debug]
param([Parameter(Mandatory)][string]$InFile, [string]$OutFile, [string]$Alias = 'noteharmony',
  [ValidateSet('release', 'debug')][string]$Kind = 'release')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dir = Join-Path $root '.signing'
$certDir = if ($Kind -eq 'debug') { Join-Path $dir 'debug' } else { $dir }
$p12 = Join-Path $dir "$Alias.p12"
$cer = Get-ChildItem $certDir -Filter *.cer -ErrorAction SilentlyContinue | Select-Object -First 1
$p7b = Get-ChildItem $certDir -Filter *.p7b -ErrorAction SilentlyContinue | Select-Object -First 1
foreach ($x in @($p12, $cer, $p7b)) { if (-not $x -or -not (Test-Path $x)) { throw "缺签名文件（$Kind，见 docs\SIGNING-STEPS.md）：要 $Alias.p12，以及 $certDir 里的 *.cer、*.p7b" } }
if (-not $OutFile) { $OutFile = $InFile -replace 'unsigned', "signed-$Kind" }
$sec = Get-Content (Join-Path $dir 'keystore.pwd') | ConvertTo-SecureString
$pw = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec))
. "$PSScriptRoot\env.ps1"
$jar = "$env:DEVECO_SDK_HOME\default\openharmony\toolchains\lib\hap-sign-tool.jar"
java -jar $jar sign-app -mode localSign -keystoreFile $p12 -keystorePwd $pw -keyAlias $Alias -keyPwd $pw -signAlg SHA256withECDSA -profileFile $p7b.FullName -appCertFile $cer.FullName -inFile $InFile -outFile $OutFile
$code = $LASTEXITCODE; $pw = $null
if ($code -ne 0) { throw "sign-app 失败 ($code)" }
"signed ($Kind): $OutFile"
