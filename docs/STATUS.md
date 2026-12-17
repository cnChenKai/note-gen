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

## 在做
- 下次云调试：装 probe6（1000007，shim 修了 Promise 链），确认前端越过锁屏；顺带做冷启动复测（升级安装后 localStorage 计数 ≥ 1、"already unpacked"）、V-12 IME 冒烟、V-19 demo（1000005）装机
- 之后：V-10 设备侧、V-12~V-18、V-21（按免费额度）

## 阻塞
- 开发者控制台登录失效，要用户重新登录（第 5 次会话结束后）
- 云调试上传 HAP 要用户点同意确认卡片；第 4、5 次会话共 3 张卡片过期（免费额度剩 260 分钟）
- 本机命令行再次卡住（连 `echo ok` 都超时），卡住前最后一条命令是不带 `--no-pager` 的 `git diff`；shim 修复与 probe6 版本号未提交

## 需要用户（到那一步再叫）
- 重新登录开发者控制台；云调试上传文件时点同意确认卡片

## 已知问题
- 原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放在 `asyncMethodList`，按官方文档异步方法拿不到返回值（MCP 复核 C3）；V-07/V-08 实现时改为同步方法返回 Promise
