@echo off
"C:\Users\yxxck\HarmonyOS\command-line-tools\sdk\default\openharmony\native\llvm\bin\clang++.exe" -target x86_64-linux-ohos --sysroot=C:\Users\yxxck\HarmonyOS\command-line-tools\sdk\default\openharmony\native\sysroot -D__MUSL__ %*
