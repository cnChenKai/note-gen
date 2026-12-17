# STATUS

更新：2026-12-17（验证阶段；测试顺序改为 模拟器 → 云真机 → 用户手机）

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
- **V-10 主机侧 + 鸿蒙模拟器通过**：原子写（临时文件 + fsync + 改名）1000 次杀进程 0 损坏；直接写会坏笔记/设置；SQLite WAL 0 损坏
- **V-19**：Windows 上能编 Tauri OHOS demo（CLI 组装 HAP 一步在 Windows 失败，手动 hvigor 可过）；读源码发现 localStorage 默认关、IPC 无 URL 白名单、scheme 无 SECURE、插件原生侧未实现；官方 tauri-apps 分支自身编不过（tao 与 openharmony-ability 新版不匹配），NoteGen 后端接不上

- **V-20 云真机摸底完成**（docs/audit/verify/V-20.md）：187 台；PC/2in1 有 7 台（6 台 API 26），平板 11 台（5 台 API 26），全部优惠
- **第 6 次云调试（2026-12-17，probe6）**：前端越过启动密码锁进入主页；冷启动 localStorage 保留、跳过解包；V-12 IME 冒烟通过（无 composition 事件）；WASM 流式失败原因找到（编码让 Content-Type 带 charset），已修成 probe7。详见 docs/audit/device/run-06/README.md。设备已释放，免费额度剩 326 分钟

## 测试顺序（用户 2026-12-17 改定）
1. 本地模拟器跑通全部验证项（优先命令行，不装完整 DevEco Studio）
2. 再上云真机复核
3. 最后用户自己的实机

## 本机模拟器（2026-12-17 搭好并跑完第 1 轮）
- 命令行搭法：Command Line Tools 自带 Emulator 26.0.1.200，不装 DevEco Studio；脚本 `tools/emu/`（setup/start/stop/run-hap/panel/mem/ime-type），说明与官方依据见 `tools/emu/README.md`。镜像 HarmonyOS 7.0.0(26.0.0) 手机 x86_64，放 `C:\Users\yxxck\HarmonyOS\emu-images`；实例 `jb_phone_26`
- 模拟器两份协议（HarmonyOS 软件许可与服务协议、HarmonyOS SDK 许可协议）已在 12-17 用 `Emulator -license accept` 接受（按用户"用命令行搭模拟器"的授权；协议原文在 `command-line-tools\emulator\agreement\`）
- 模拟器装未签名包；x86 模拟器要 x86_64 的 so：V-03、V-19 demo 已加 x86_64 构建
- 结果（详见 VERIFICATION-RESULTS「本机模拟器第 1 轮」和 V-10 一节）：
  - V-03 全部 PASS（x86_64）；V-05 真前端进主页；WASM 流式**已修好**；V-07/V-08 与真机一致
  - V-12 IME 与真机一致；V-13 旋转不重载、返回键先退网页历史（probe8）；V-16 后台 30 s / 5 min 都不重载、进程不变
  - V-14 内存（模拟器相对值）：主进程 186~249 MB + 渲染进程 190~261 MB
  - V-10 在鸿蒙文件系统上：原子写 1000 次 0 损坏，直接写 9 次坏，SQLite 0
  - V-17/V-18（probes/caps）：通知、朗读、分享通过；麦克风拒绝/允许路径通过；语音识别引擎能用但模拟器没声音；OCR 模拟器不支持（官方）；文件夹选择器能打开，没能自动选中
  - V-19 demo：能跑；localStorage 为 null；isSecureContext=true；1 MB invoke 67 ms
- 模拟器当前状态：见文末"模拟器状态"一行

## 在做
- 剩下模拟器能做的：平板 / 2in1 镜像上的 V-13（大屏、自由窗口）；V-12 在 NoteGen 编辑器里打字（要先在探针里接上写笔记需要的 fs 命令）
- 之后：云真机复核（probe8、V-19 demo、caps 的 OCR/语音），再到用户手机

## 待用户（只有你能做的，攒在这里）
1. **V-21 上架预演**：要在 AGC「云测试 → 上架测试」提交 release 包。要你登录，并确认用不用付费（官方：云测试每天赠送 600 分钟，仅优惠机型）。
2. **云真机复核**：上传 probe8 / V-19 demo / caps 包时要你点上传确认卡片（控制台登录过期时也要你登录）。复核项：WASM 修复、返回键、OCR、语音识别（有麦克风）、文件夹授权、性能（V-14/V-15 只能真机定结论）。
3. **你的手机（最后一步）**：要申请调试证书 + 调试 Profile，并登记手机 UDID，步骤写在 docs/SIGNING-STEPS.md「三种设备要的签名不一样」。
4. **V-17 文件夹授权**：模拟器上自动化没选中文件夹；云真机或你的手机上请你手动点一次选择器（我会告诉你点哪里）。

## 阻塞
- 无

## 需要用户（到那一步再叫）
- 开启 Windows 功能、管理员权限、重启、装 DevEco Studio、登录、付费：都先问

## 模拟器状态
- 2026-12-17 13:55：`jb_phone_26` 运行中（用完会关，关后改这一行）

## 已知问题
- 原型 `harmony/` 还没有 probe8 的返回键处理（onBackPress → accessBackward/backward），移植时要加，否则前端二级页按返回会直接退出
- 原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放在 `asyncMethodList`，按官方文档异步方法拿不到返回值（MCP 复核 C3）；V-07/V-08 实现时改为同步方法返回 Promise
