# STATUS

更新：2026-12-16（验证阶段）

## 已完成
- 路线 b′ 已确认；docs/ARCHITECTURE.md 与 docs/VERIFICATION-PLAN.md（V-01~V-21）完成
- docs/audit/：Rust 依赖/模块审计、数据与同步审计、功能模块审计、命令白名单草案、官方文档缓存；脚本在 tools/audit/（可重跑）
- Rust 1.100.1 装在 `.toolchain/`（不改系统 PATH）；`tools/rust-ohos-env.ps1` 进程内设置
- **V-01 通过**：Windows 主机交叉编译到 aarch64-unknown-linux-ohos
- **V-02 通过（编译）**：上游 31 个非 tauri 依赖一起编到 ohos；须关掉 reqwest / reqwest_dav 默认 TLS（否则 openssl-sys 失败）
- **官方知识 MCP 复核**：全部 `[文档:…]` 引用已核；11 处更正（C1–C11）已回写 ARCHITECTURE / VERIFICATION-PLAN；记录见 docs/VERIFICATION-RESULTS.md
- MCP 客户端：tools/hdk-mcp.ps1、hdk-batch.ps1、hdk-getdocs.ps1（工具箱看不到 huawei-dev-knowledge 工具时用）
- AGENTS.md、.kiro/steering/harmony-docs-first.md：核验渠道改为首选 huawei-dev-knowledge MCP
- VERIFICATION-PLAN：平板、电脑形态、实体键盘/手写笔相关项标「暂缓」（用户答复：暂无实体平板，先手机）

- **V-02 体积**：探针 so strip 后 10.1 MB（下载约 4.7 MB）；文档导入类 crate 占 .text 约 40%，建议放进 feature；opt=s 优于 z；panic=abort 暂不用
- **V-11 准备**：电脑版 v0.40.1 样本已导出到 samples/desktop/（不入库），用户原设置已恢复并核对

- **V-03 本机部分通过**：Rust staticlib 经 CMake 链成 libentry.so（SONAME、只依赖 libace_napi/libc++_shared/libc），release HAP 11.0 MB
- **V-09 S1 主机侧通过**：bundled SQLite 3.46.0 功能全过；上游 DDL 在电脑版样本库上重放幂等；设备侧探测已打进 V-03 HAP
- **V-04 通过（15/15）**：上游加解密原文件直接编译 + 纯函数原样复制（防漂移测试）；向量来自 Python/Node 独立实现；电脑版样本备份读取与解压逐字节一致；发现 Rust(Unicode 18) 与 JS(Unicode 17) 有 20 个字母大小写折叠不一致（影响 outbox.ts:716，建议改调核心）

- **品牌已定**：轻萃 / JotBrew，包名 `com.mubibai.jotbrew`（取代 notehomo）；`brand.json` 是唯一来源，`tools/apply-brand.ps1` 校验包名与应用名并同步到原型、所有探针、V-19 demo；上架清单见 docs/PUBLISH.md
- **签名与云调试已通**：发布证书与 Profile 已申请；`tools/sign-hap.ps1` 签 release 包；云调试已跑 3 次有效会话（Mate 90 一次，OSTA O1 Pro 两次）
- **V-03 真机通过**（Mate 90，HarmonyOS 7.0.0.130，API 26）
- **V-05~V-08 两台真机已测**：桥只在本页可调（iframe 看得到对象但调不动）；大数据走 MessagePort（1 MB 约 19 ms）；手势触发的剪贴板写入可用；WASM 流式加载仍失败（现前端用不到）
- **包体积已解决**：前端以 rawfile/web.zip 携带，首次启动解到沙箱（真机 249 ms），HAP 从 36 MB 降到 10.5 MB
- **V-05 真前端在真机上加载成功**（47 个资源全命中、0 外部请求），停在启动密码锁页：正式移植必须先实现 plugin-store 与 fs exists
- **V-10 主机侧通过**：原子写（临时文件 + fsync + 改名）1000 次杀进程 0 损坏；直接写会坏笔记/设置；SQLite WAL 0 损坏
- **V-19**：Windows 上能编 Tauri OHOS demo（CLI 组装 HAP 一步在 Windows 失败，手动 hvigor 可过）；读源码发现 localStorage 默认关、IPC 无 URL 白名单、scheme 无 SECURE、插件原生侧未实现；官方 tauri-apps 分支自身编不过（tao 与 openharmony-ability 新版不匹配），NoteGen 后端接不上

- **V-20 云真机摸底完成**（docs/audit/verify/V-20.md）：187 台；PC/2in1 有 7 台（6 台 API 26），平板 11 台（5 台 API 26），全部优惠
- **第 6 次云调试（2026-12-17，probe6）**：前端越过启动密码锁进入主页；冷启动 localStorage 保留、跳过解包；V-12 IME 冒烟通过（无 composition 事件）；WASM 流式失败原因找到（编码让 Content-Type 带 charset），已修成 probe7。详见 docs/audit/device/run-06/README.md。设备已释放，免费额度剩 326 分钟

## 测试顺序（用户 2026-12-17 改定）
1. 本地模拟器跑通全部验证项（优先命令行，不装完整 DevEco Studio）
2. 再上云真机复核
3. 最后用户自己的实机

## 重启后从这里继续（用户开启了 Hyper-V，2026-12-17 需重启）
1. 先用只读命令确认 Hyper-V 已启用（不用 WMI/CIM；每条设超时）：
   - `systeminfo`（看「Hyper-V 要求」一节是否写"已检测到虚拟机监控程序"）
   - `bcdedit /enum {current}`（看 `hypervisorlaunchtype Auto`；可能要管理员权限，拿不到就只用 systeminfo）
2. 用 huawei-dev-knowledge 查命令行模拟器：command-line-tools 自带的 `emulator\Emulator.exe`、`bin\Emulator.bat`、sdkmgr 或 DevEco CLI 能否下载镜像、创建/启动/关闭模拟器；有没有 API 26 的手机/平板/PC 镜像；Windows 前提。若只能经 DevEco Studio，就停下问。
3. 查 hdc 装 HAP、启动应用、截图、取日志的命令，和命令行 UI 自动化（hypium / uitest）。流程脚本写到 `tools/emu/`。
4. 镜像放 `C:\Users\yxxck\HarmonyOS` 下，可用代理 127.0.0.1:10808；启动前看 resource_status，一次只开一个模拟器。
5. 模拟器上先装：V-03（`probes/v03-napi`）、probe7（`probes/arkweb`，1000008）、V-19 demo（1000009）。再做 V-12~V-18、V-21。
6. 提前查好：发布证书签的包能否直接装到用户手机，还是要调试证书和设备 UDID，写进 docs/SIGNING-STEPS.md。

## 阻塞
- 无（等电脑重启）

## 需要用户（到那一步再叫）
- 开启 Windows 功能、管理员权限、重启、装 DevEco Studio、登录、付费：都先问

## 已知问题
- 原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放在 `asyncMethodList`，按官方文档异步方法拿不到返回值（MCP 复核 C3）；V-07/V-08 实现时改为同步方法返回 Promise
