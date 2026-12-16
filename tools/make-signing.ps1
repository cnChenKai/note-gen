# 由用户本人运行一次：生成签名密钥库(.p12)和证书请求文件(.csr)。
# 依据: 「搭建流水线」中 hap-sign-tool generate-keypair / generate-csr 写法
#   https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hmos-command-line-building-app (API 26.0.0)
# 口令只在本机：用 Windows DPAPI 加密存到 .signing\keystore.pwd（只有当前 Windows 账号能解开），
# 供 tools\sign-hap.ps1 自动签名。.signing\ 不入库（.gitignore）。
param([string]$Alias = 'noteharmony')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dir = Join-Path $root '.signing'
New-Item -ItemType Directory -Force $dir | Out-Null
$p12 = Join-Path $dir "$Alias.p12"; $csr = Join-Path $dir "$Alias.csr"
if (Test-Path $p12) { throw "已存在 $p12 ，不覆盖。若要重做，请先自己移走它。" }

$s1 = Read-Host '设置签名口令（至少 8 位，含大小写字母/数字/符号中的两种以上）' -AsSecureString
$s2 = Read-Host '再输入一次' -AsSecureString
$b1 = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s1))
$b2 = [Runtime.InteropServices.Marshal]::PtrToStringUni([Runtime.InteropServices.Marshal]::SecureStringToBSTR($s2))
if ($b1 -ne $b2) { throw '两次输入不一致' }
if ($b1.Length -lt 8) { throw '口令太短' }

. "$PSScriptRoot\env.ps1"
$jar = "$env:DEVECO_SDK_HOME\default\openharmony\toolchains\lib\hap-sign-tool.jar"
java -jar $jar generate-keypair -keyAlias $Alias -keyAlg ECC -keySize NIST-P-256 -keystoreFile $p12 -keyPwd $b1 -keystorePwd $b1
if ($LASTEXITCODE -ne 0) { throw 'generate-keypair 失败' }
java -jar $jar generate-csr -keyAlias $Alias -signAlg SHA256withECDSA -subject "CN=$Alias,OU=NoteGen-Harmony,O=NoteGen-Harmony,L=Wuhan,ST=Hubei,C=CN" -keystoreFile $p12 -outFile $csr -keyPwd $b1 -keystorePwd $b1
if ($LASTEXITCODE -ne 0) { throw 'generate-csr 失败' }
ConvertFrom-SecureString $s1 | Set-Content (Join-Path $dir 'keystore.pwd') -Encoding ascii
$b1 = $null; $b2 = $null
"完成：`n  密钥库 $p12`n  证书请求文件 $csr  ← 下一步上传到华为开发者中心"
