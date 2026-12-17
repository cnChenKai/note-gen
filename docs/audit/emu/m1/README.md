# M1 本机模拟器结果（2026-12-17 晚，jb_phone_26：HarmonyOS 7.0.0.107，API 26.0.0，x86_64）

装的是诊断包（`tools\build-app.ps1 -Abi x86_64 -Diag`，未签名）：代码和正式包一样，多了 DevTools、右侧「D」面板和强杀测试。
测试脚本全程用真输入：点按用 `uitest uiInput click`，打字用小艺输入法 26 键（`tools\emu\ime-type.ps1`），返回键用
`uitest uiInput keyEvent Back`；页面状态用 DevTools 读（`tools\emu\devtools.ps1` + `cdp.mjs`）。

## 功能检查 `tools\emu\m1-func.ps1`（`../m1-func/20261217-2017/`，0.1.0-b6-diag）

全部通过（`result.json`）：

| 检查 | 结果 |
|---|---|
| 全新安装后启动进主页 | 进入 `/mobile/chat`（`01-home.png`） |
| 用输入法新建笔记 | 名字打拼音 `ceshi` 选词 →「测试」（`02-name.png`） |
| 编辑器里输入中英文 | `你好世界hello world`（`03-typed.png`） |
| 系统返回键 | 第 1 次收起键盘，第 2 次关编辑器回到文件列表，应用不退出（`04-after-back.png`） |
| 笔记落盘 | `appdata/article/测试.md` 内容 = `你好世界hello world` |
| 改设置 | 常规设置 → 主题选「暗色」（`05-dark.png`） |
| 设置子页按返回 | 回到上一页，应用不退出 |
| 在主页（标签页根）按返回 | 先关掉还开着的「我的」面板，再按一次应用退到后台（系统默认行为）；再启动回到原页 |
| 外部请求 | 应用自己发出的 0 个；前端想连的 2 个上游服务（`download.notegen.top` 配置中心、模型策略）被拦下 |
| 强停后冷启动 | 回到「写作」页，`测试.md` 和内容都在，暗色主题还在（`06-after-restart.png`） |
| 冷启动到主页 | 5 次：1829 / 2048 / 1733 / 1785 / 1777 ms，中位 **1785 ms**；全新安装首次 3981 ms（含解包、建库） |
| 崩溃 | hilog 里没有本应用的崩溃 / 卡死记录 |
| 内存（PSS，只看相对值） | 主进程 199 MB + 渲染进程 244 MB（`mem.txt`；官方：模拟器不适合测资源占用） |

前端调用了、宿主还没实现的命令（统一回「未实现」，前端各自降级，不卡）：`plugin_read_host_state`、`plugin:fs|watch`、
`list_system_fonts`、`get_system_media_permissions`。

## 强杀测试 `tools\emu\m1-killtest.ps1`（PLAN §8：保存过程中强杀 100 次）

应用（诊断包）在循环里不停保存一份 32 KB 设置和一篇 64 KB 笔记，走的是前端同一条保存路径（`StoreService` → Rust 核心原子写）；
前端页面同时在加载、写它自己的 `store.json`。脚本随机 1.2~4 s 后用 `aa force-stop` 强停进程（shell 没有权限 `kill -9` 应用进程），
再启动；新进程先检查上一轮留下的两份文件和前端的 `store.json`，再接着写。

| 轮次 | 包 | 强杀 | 设置坏 / 丢 | 笔记坏 / 丢 | 前端 store.json 坏 | 落在写入中途（留下临时文件） |
|---|---|---|---|---|---|---|
| `../m1-killtest/20261217-1958/` | b4 | 100 | 0 / 0 | 0 / 0 | 0 | 70 |
| `../m1-killtest/20261217-2022/` | b6（最终） | 100 | **0 / 0** | **0 / 0** | **0** | 60 |

临时文件下次启动时由核心清掉，没有被当成数据读。断电仍测不了（模拟器和云真机都做不到，已知缺口）。

## 测试中发现并已修的问题

| 现象 | 原因 | 修法 |
|---|---|---|
| 新建空笔记失败「Parameter must be string and the length greater than 0」 | `util.Base64Helper` 不接受空输入 | 空数据单独处理（`bridge/Util.ets`） |
| 首页初始化报 `execute_record_transaction` 未实现 | 上游 Rust 命令（`record_transaction.rs`），启动时就用 | 在 Rust 核心实现（同一事务、标量绑定、`expectedRows`） |
| 编辑器里按返回直接退出应用 | 文件列表也有页头，脚本取到了隐藏的那个按钮 | shim 只认和编辑区同在的可见页头 |
| 强杀测试第一版 0 次落在写入中途 | 启动时的全局清理比检查先跑，把临时文件先删了 | 诊断检查放到清理之前 |
| `encodeInto('')` 没有 buffer | ArkTS TextEncoder 空串行为 | 空串直接写空文件 |

## 正式包（非诊断）冒烟（`release-sanity/`，0.1.0-b8，x86_64）

刚开机的模拟器上全新安装：解包 951 ms，进入主页（`screen.png`），冷启动到主页 7787 ms（模拟器刚启动，偏慢）；没有「D」面板、没有 DevTools 端口（`/proc/net/unix` 里没有 `webview_devtools_remote`）、没有 `[DIAG]` 日志；同样只拦下 2 个 notegen.top 请求。
