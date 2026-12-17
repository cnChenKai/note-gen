. "$PSScriptRoot\env.ps1"
Set-Location "$PSScriptRoot\..\harmony"
hvigorw.bat assembleHap --mode module -p product=default -p module=entry@default --no-daemon
Get-ChildItem -Recurse -Filter *.hap | ForEach-Object { "$($_.FullName) $($_.Length)" }
