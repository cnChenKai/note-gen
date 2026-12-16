# 验证结果 (VERIFICATION-RESULTS)

## V-01 Rust 交叉编译到 aarch64-unknown-linux-ohos（Windows 主机） — 通过（cdylib）
- 环境: rustc 1.100.1 (MSVC host, rustup 装在 .toolchain/，--no-modify-path)；`rustup target add aarch64-unknown-linux-ohos` 成功（Tier 2，无需自编 std）。
- 链接器: SDK 自带 clang.exe，用 `tools/ohos-cc/*.cmd` 包装（-target aarch64-linux-ohos --sysroot=SDK\native\sysroot -D__MUSL__）；环境设置见 `tools/rust-ohos-env.ps1`（仅进程内）。
- 证据: `core-probe/` 最小 cdylib，1.6s 构建成功；`llvm-readelf -h` => ELF64, DYN, Machine AArch64；libcore_probe.so 481 KB。
- 复现: `. .\tools\rust-ohos-env.ps1; cd core-probe; cargo build --target aarch64-unknown-linux-ohos --release`
- 依据: rustc book「aarch64-unknown-linux-ohos」(Tier 2)；SDK 26.0.1 native/llvm。注意: 上述 rustc book 引用来自训练记忆与 target 实测，未用官方 MCP 核对（MCP 不可用）。
- 遗留: staticlib 产物见下一次构建确认；运行时加载未验证（属 V-03）。
