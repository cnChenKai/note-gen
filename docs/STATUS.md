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
- **V-05~V-08 ArkWeb 探针 HAP 已构建**（`probes/arkweb`，含真前端 36 MB）；页面逻辑已在主机无头 Chrome 跑通；设备部分等签名
- 发现：HAP 内 rawfile 不压缩，带前端的包约 36 MB（前端压缩后 10.5 MB）；后手见 VERIFICATION-RESULTS V-05~V-08
- **V-19**：Windows 上能编 Tauri OHOS demo（CLI 组装 HAP 一步在 Windows 失败，手动 hvigor 可过）；读源码发现 localStorage 默认关、IPC 无 URL 白名单、scheme 无 SECURE、插件原生侧未实现；官方 tauri-apps 分支自身编不过（tao 与 openharmony-ability 新版不匹配），NoteGen 后端接不上

## 在做
- 不需要真机的其它项：V-10 崩溃安全（主机侧）、V-12~V-18 的探针准备

## 阻塞
- 真机项（V-03、V-05~V-09、V-19 设备部分）：等用户按 docs/SIGNING-STEPS.md 申请发布证书与 Profile（包名 com.mubibai.jotbrew，建好不可改；第 1 步本机密钥用户已做完）

## 需要用户（到那一步再叫）
- V-03 真机：签名文件（docs/SIGNING-STEPS.md）；之后登录云调试

## 已知问题
- 原型 `harmony/entry/src/main/ets/pages/Index.ets` 把 `call` 放在 `asyncMethodList`，按官方文档异步方法拿不到返回值（MCP 复核 C3）；V-07/V-08 实现时改为同步方法返回 Promise
