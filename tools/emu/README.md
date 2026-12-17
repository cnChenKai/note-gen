# 本机模拟器（命令行）

只用 Command Line Tools 自带的 `emulator\Emulator.exe` 和 `hdc`，不装 DevEco Studio。

```powershell
cd C:\Users\yxxck\Workspaces\NoteGen-Harmony
.\tools\emu\setup.ps1                  # 下载手机镜像 HarmonyOS 7.0.0(26.0.0)、创建实例 jb-phone-26（已有就跳过）
.\tools\emu\start.ps1                  # 启动并等到 hdc 能用（一次只开一个）
.\tools\emu\run-hap.ps1 -Hap probes\arkweb\entry\build\default\outputs\default\entry-default-unsigned.hap -Out docs\audit\emu\probe7 -LogFilter '\[PROBE\]'
.\tools\emu\stop.ps1                   # 用完就关
.\tools\emu\run-all.ps1                # 一键: 启动 → 依次装 V-03 / probe / V-19 → 截图和日志 → 关闭
```

| 文件 | 作用 |
|---|---|
| `emu-env.ps1` | 路径、带超时的 `Invoke-Emu` / `Invoke-Hdc`（stdin 为空，避免交互卡住） |
| `setup.ps1` | `-imageList` → `-install` → `-create` |
| `start.ps1` | `-start`，再 `hdc tconn 127.0.0.1:5555`，等 `bm dump -a` 有输出 |
| `run-hap.ps1` | 卸载 → `hdc install -r` → `aa start` → `uitest screenCap` → `hilog -x` |
| `stop.ps1` | `-stop` |
| `run-all.ps1` | 上面几步串起来 |

## 本机情况（2026-12-17）

- Windows 11 专业版 26300，Intel 6 核，内存 48 GB，Hyper-V 已开（systeminfo「已检测到虚拟机监控程序」）。满足「模拟器使用环境」最低要求（16 GB 内存、SLAT、Hyper-V）。
- Command Line Tools 26.0.1.450，Emulator 26.0.1.200（`supportVersion 7.0-hos-single-6`）。
- 云端可下的 API 26 镜像：phone / tablet / 2in1 都有 `HarmonyOS 7.0.0(26.0.0)`（7.0.0.107）和 `HarmonyOS 7.0.0(26.0.1)`（7.0.0.130）。按项目基线用 26.0.0。手机镜像 2,090,038,765 字节。
- 两份协议（HarmonyOS 软件许可与服务协议、HarmonyOS SDK 许可协议）已在 2026-12-17 用 `Emulator -license accept` 接受（用户授权搭模拟器时）。

## 模拟器和真机不一样的地方（官方「模拟器与真机的差异」，API 26.0.0）

| 方面 | 模拟器 | 影响哪些验证项 |
|---|---|---|
| 性能、内存、功耗 | 用电脑资源，**结果只能看相对差异** | V-14、V-15 只能在真机定结论 |
| 签名 | 装未签名包；**发布 Profile 签的包装不上**；受限权限自动放行 | 权限弹窗与拒绝路径（V-18）要真机 |
| 显示 | 不能调亮度，颜色、锯齿和真机不同 | 界面观感 |
| 多媒体 | 不支持 heif、视频录制/转码/录屏；视频只播 h264 | V-18 里的媒体部分 |
| 摄像头/麦克风 | 依赖电脑设备 | 语音识别（V-18）可能用不了 |
| TEE / NPU / 生物识别 / 蓝牙 / NFC / SIM / USB | 不支持或部分不支持 | 安全类、AI 类 Kit；OCR 可能受限（V-18） |
| 各 Kit | 各 Kit 简介里写了差异，例如应用市场服务、App Linking 不支持 | 上架相关（V-21）走云测试 |

依据:
- 模拟器工具（Emulator）<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-commandline-emulator>
- 通过命令行使用模拟器 <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-emulator-command-line>
- 使用环境 <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-emulator-requirements>
- 模拟器与真机的差异 <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-emulator-specification>
- Ability Kit 简介（模拟器支持情况：未签名可装、发布 Profile 不可装）<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/abilitykit-overview>
- hdc <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/hdc>；aa 工具 <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/aa-tool>；uitest <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/uitest-guidelines>；hilog <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/hilog>
- 另有 DevEco CLI（`npm install -g @deveco/deveco-cli@stable`，`devecocli emulator ...`，ide-deveco-cli-install / ide-deveco-cli-options），是给智能体用的 npm 包；本机不用它，Emulator.exe 已够用，免装新依赖。
