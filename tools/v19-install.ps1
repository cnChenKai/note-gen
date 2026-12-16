. "$PSScriptRoot\..\tools\rust-ohos-env.ps1"
$log = "$PSScriptRoot\..\.toolchain\v19-install.log"
"start $(Get-Date -Format o)" | Set-Content $log
cargo install tauri-cli --git https://github.com/tauri-apps/tauri --branch feat/open-harmony --locked *>> $log
"tauri-cli exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
cargo install ohrs --locked *>> $log
"ohrs exit=$LASTEXITCODE $(Get-Date -Format o)" | Add-Content $log
