# STATUS

更新：2026-12-17 20:30（**正式开发 M1 进行中**：做的 6 条都完成，模拟器上功能和强杀测试通过；下一步云真机）

## M1 进度（范围与完成标准：`docs/PLAN.md` §8，用户 2026-12-17 确认）

做的 6 条：

| # | 内容 | 状态 | 在哪 |
|---|---|---|---|
| 1 | 正式外壳：前端 `web.zip` + 构建号 `web.ver`，每个构建首次启动解到沙箱（`web.new` 换入，中途被杀会重来）；拦截层供文件、只给文本设编码、JS 带 `ResponseDataID` 走 CodeCache；外站请求 403、外站导航拦下 | 完成 | `harmony/entry/src/main/ets/web/WebAssets.ets`、`pages/Index.ets` |
| 2 | 已知问题：返回键（关对话框 → 关编辑器 → 网页历史 → 标签页根退到后台）；桥方法放 `methodList` 返回 Promise；`permission` 只放行本源 | 完成 | `pages/Index.ets`、`harmony/shim/tauri-shim.js`、`bridge/Bridge.ets` |
| 3 | 首屏命令：`plugin:store`、`plugin:fs`（读写/建目录/列目录/删除/改名/stat 等）、`plugin:sql`、`plugin:os` locale、`plugin:http` fetch（上游 notegen.top 服务一律拦）、`close_developer_tools`、`track_analytics_event`（空实现）、`set_mobile_system_bars`、`get_app_storefront_country_code`；另加首屏要用的 `execute_record_transaction` | 完成 | `bridge/*.ets` |
| 4 | Rust 核心 `notegen-core`：自带 SQLite（与电脑版同一份 3.46.0）+ 原子写，N-API，staticlib 链进 `libentry.so`、隐藏 Rust 符号 | 完成（主机 12 个单测） | `core/`、`harmony/entry/src/main/cpp/` |
| 5 | 没实现的命令统一回「command not implemented on HarmonyOS」并记一次日志 | 完成 | `bridge/Bridge.ets` |
| 6 | 用到的鸿蒙接口在注释里写官方依据（API 26.0.0，huawei-dev-knowledge MCP，整篇缓存 `docs/audit/mcp-docs/`） | 完成 | 各文件头 |

完成标准：

| 标准 | 模拟器 | 云真机 | 证据 |
|---|---|---|---|
| 启动进主页；新建笔记、中英文输入、保存；划掉重开笔记和设置都在；二级页返回不退出；0 外部请求；无崩溃 | **通过** | 待测 | `docs/audit/emu/m1/README.md`、`docs/audit/emu/m1-func/20261217-2017/` |
| 保存中强杀 100 次，设置和笔记 0 损坏 | **通过**（2 轮各 100 次，0 损坏，60~70 次落在写入中途） | 待测（应用内 restartApp 自重启方式） | `docs/audit/emu/m1-killtest/` |
| 首个性能基线：云真机冷启动到主页时间、内存 | 模拟器参考：冷启动中位 1785 ms；PSS 199 + 244 MB（只看相对值） | 待测 | 同上 |
| 包体积记在 PUBLISH.md | 已记：arm64 release HAP 12,283,817 B | — | `docs/PUBLISH.md` |
| 用户实机装上一次 | — | — | 要调试证书和 UDID（`docs/SIGNING-STEPS.md`），最后一步 |

构建：`.\tools\build-app.ps1 [-Abi arm64-v8a|x86_64] [-Mode release] [-Diag] [-Build n]`（诊断包带 DevTools、右侧「D」面板和强杀测试，只用于测试，不发布）。
模拟器测试：`.\tools\emu\m1-func.ps1 -Hap <诊断包>`、`.\tools\emu\m1-killtest.ps1`。

## 验证阶段（已完成）
- 验证阶段（V-01~V-21）2026-12-17 收尾。逐项结论、路线结论、被推翻的假设、已知问题：`docs/VERIFICATION-SUMMARY.md`。
- 路线确认：自建宿主（ArkTS + ArkWeb + N-API + Rust 核心）。Tauri OHOS 分支对照后不采用。
- 移到开发阶段的真机项：选文件夹、有声音的语音识别、真机性能、用户实机安装、2in1 上的 V-13、V-21 上架预演（等正式版 HAP，只选 1 台优惠机型）。朗读、分享已在第 7 次云调试测过并通过。
- 第 7 次云调试（2026-12-17 两段会话，免费额度内）：WASM 流式、返回键、OCR、通知、朗读、分享在真机确认；详见 `docs/audit/device/run-07/README.md`。云调试免费额度剩 268 分钟。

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
- M1：云真机复核（OSTA O1 Pro 优先），之后用户实机
- 工作区带完整历史并入 fork `cnChenKai/note-gen` 的 `harmony/port` 分支 `ohos/` 子目录（2026-12-17，用户选方案 B）；M1 里程碑点再同步一次

## 待用户（只有你能做的，攒在这里）
1. ~~确认 M1 范围与完成标准~~（2026-12-17 已确认）。
2. **云真机复核要你在场点一下**：上传测试包时会弹「上传确认」卡片，要你点允许。12-17 21:00 左右弹的两张都没人点、过期了，那次 20 分钟会话空跑用完（免费额度，未扣费；剩 248 分钟、14 次）。你在的时候说一声，我开会话、弹卡片，你点允许后其余我来做（约 30 分钟）。要传的包已签好：`C:\Users\yxxck\HarmonyOS\jb-out\jotbrew-0.1.0-b7-diag-arm64-signed.hap`。
3. **你的手机（M1 最后一步）**：登记手机 UDID、申请调试证书和调试 Profile。照着做的步骤在 `docs/SIGNING-STEPS.md`「把轻萃装到你自己的手机上」，约 20 分钟。
4. **V-17 文件夹授权（M2）**：云真机或你的手机上请你手动点一次选择器（我会告诉你点哪里）。
5. **V-21 上架预演（有正式版 HAP 时）**：只选 1 台优惠机型（约 310 分钟，在每天 600 分钟免费额度内），提交前再问你。

## 阻塞
- M1 剩下的云真机复核和用户实机两项都要你在场（上面第 2、3 条）

## 云真机复核做什么（你点完上传卡之后，我按这个顺序做，一次会话内）
1. 装诊断包 `0.1.0-b7-diag`（arm64，发布签名），启动 → 进主页，截图；右侧「D」面板记首次冷启动时间。
2. 写作 → 新建笔记「测试」→ 屏幕键盘打中英文 → 返回键关编辑器 → 我的 → 常规设置 → 暗色 → 返回。
3. 从多任务里划掉、再点图标打开 3~5 次：笔记、文字、暗色还在；每次在「D」面板记冷启动时间。
4. 「D」面板点「内存」：主进程 PSS（hidebug）+ 能读到的渲染进程。
5. 「D」面板点「强杀×100」：应用写着文件时用 restartApp 自己重启 100 次（每次 3.2~4.7 s，约 8 分钟），结束后截图面板上的汇总。
6. 外部请求计数、未实现命令截图；释放设备。

## 需要用户（到那一步再叫）
- 开启 Windows 功能、管理员权限、重启、装 DevEco Studio、登录、付费：都先问

## 模拟器状态
- 2026-12-17 20:25：M1 测完已关（没有 Emulator 进程）。实例 `jb_phone_26`、`jb_tablet_26` 保留在 `C:\Users\yxxck\HarmonyOS\emu-instances`
- 测试时把模拟器 hilog 缓冲调到 16M、关了流控（`hilog -G 16M`、`-Q pidoff/domainoff`），只影响模拟器
- `hdc fport ls/rm` 偶尔卡住 10~20 s，脚本已带超时并重试

## 已知问题（全表与处理办法见 `docs/VERIFICATION-SUMMARY.md` §4）
- ~~返回键、asyncMethodList、原子写没有 fsync~~：M1 已修（见上表第 2、4 条）
- 前端还会调 4 个没实现的命令：`plugin_read_host_state`、`plugin:fs|watch`、`list_system_fonts`、`get_system_media_permissions`（回「未实现」，前端自己降级，不卡）；M2 按需要实现
- 上游 `isMobileDevice()` 把 `ohos` 一律当手机，平板/2in1 也进手机界面
- 小艺输入法没有组字（composition）事件，依赖它的上游逻辑不会触发
- 包体：前端 `web.zip` 已解决；Rust so 约 9.7 MB 不压缩，应用市场下载是否再压缩未验证
