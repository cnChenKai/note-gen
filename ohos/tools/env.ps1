# 只在当前 PowerShell 进程内设置，不改系统环境变量。用法: . .\tools\env.ps1
$h = 'C:\Users\yxxck\HarmonyOS\command-line-tools'
$env:DEVECO_SDK_HOME = "$h\sdk"
$env:NODE_HOME = "$h\tool\node"
$env:JAVA_HOME = "$h\tool\jre"
$env:Path = "$h\bin;$h\tool\node;$h\tool\jre\bin;" + $env:Path
