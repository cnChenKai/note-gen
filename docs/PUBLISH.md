# 上架清单（PUBLISH）

品牌信息的唯一来源是 `brand.json`，改完运行 `tools/apply-brand.ps1`（会检查包名与应用名规则，并同步到所有工程）。本页只做展示与待办。

## 应用身份（2026-12-16 定）

| 项 | 值 | 状态 |
|---|---|---|
| 中文名 | 轻萃 | 已定 |
| 英文名 | JotBrew | 已定 |
| 包名 bundleName | `com.mubibai.jotbrew` | 已定；AppGallery Connect 建应用后不可改 |
| 一句话（中文） | 随手丢料、AI 萃取 | 已定 |
| 简介（中文） | 轻萃是开源笔记 NoteGen 的鸿蒙移植。想到什么，就像往杯里丢原料一样随手记下，不管顺序，不管排版。整理交给 AI，慢慢萃取、冲煮，只留下干货。 | 已定（2026-12-16 用户定稿） |
| 一句话（英文） | Toss it in. Let AI brew it. | 已定（2026-12-16 用户定稿） |
| 简介（英文） | JotBrew is a HarmonyOS port of the open-source NoteGen. Toss in your ideas like raw ingredients into a cup — no order, no formatting. When you're ready, AI slowly brews them into clear, useful notes. | 已定（2026-12-16 用户定稿） |
| vendor（app.json5 厂商描述） | `mubibai` | 已定（2026-12-16 用户定稿） |
| 版本 | 0.1.0（versionCode 1000100；2026-12-17 从 1000000 调高，高于云真机上装过的所有探针包；测试上传用 `build-app.ps1 -Build n` 再加 n） | 开发中（M1） |
| 图标 | 占位图 | 待做 |

应用名在工程里怎么生效（依据：「配置应用图标和名称」layered-image、「资源分类与访问」resource-categories-and-access，API 26.0.0，经官方知识 MCP）：
- `app.json5` 的 `label` 与入口 UIAbility 的 `label` 都指向 `$string:app_name`，桌面和"设置"里显示同一个名字。
- `AppScope/resources/zh_CN` 放"轻萃"，`base`（默认）与 `en_US` 放"JotBrew"：中文系统显示中文名，其它语言显示英文名。
- 2026-12-16 已重编原型、V-03 探针、ArkWeb 探针、V-19 demo，四个包的 `module.json` 包名都是 `com.mubibai.jotbrew`，资源里都有两个名字、没有旧名。真机桌面显示待签名后确认。

## 签名与测试包

- 签名步骤：`docs/SIGNING-STEPS.md`（发布证书 + 发布 Profile；云调试只收 release 包）。
- 上架前预演：VERIFICATION-PLAN V-21（云测试"上架测试"）。

## 已知会影响上架的事项

- **包体积**：HAP 内 rawfile 不压缩（packing-tool 文档），前端原样放进去 HAP 约 36 MB。已改为把前端打成 rawfile/web.zip，首次启动解到沙箱：**签名后 HAP 10.5 MB**（探针实测 10,500,320 B），真机首次解包 249 ms。应用市场下载是否再压缩未验证。详见 VERIFICATION-RESULTS「V-05 / V-06 / V-07 / V-08」一节。
- **M1 包体积记录（2026-12-17，`tools\build-app.ps1 -Abi arm64-v8a -Mode release`，未签名）**：

  | 部分 | 字节 | 说明 |
  |---|---|---|
  | 整个 HAP（0.1.0，arm64） | **12,283,817**（11.7 MiB） | 签名后再加签名块，云调试上传时记实际值 |
  | `resources/rawfile/web.zip` | 10,408,999 | 上游前端 816 个文件 35.9 MB 压成一个包，HAP 里不再压缩 |
  | `libs/arm64-v8a/libentry.so` | 1,782,304 | Rust 核心（SQLite + 原子写）+ N-API 薄壳 + 静态 C++ 运行库；依赖只有 `libace_napi.z.so`、`libc.so` |
  | 其它（ArkTS 字节码、资源、配置） | 约 90 KB | |

  对比：V-03 探针的 so 9.7 MB 带着全部上游依赖（加密、zip、文档解析等），M1 只带用得到的；C++ 运行库改静态链接（`OHOS_STL=c++_static`，「使用CMake构建NDK工程」）省掉了 1.3 MB 的 `libc++_shared.so`。以后加核心功能时在这里续记。
- **受限权限 `ohos.permission.FILE_ACCESS_PERSIST`**（记住用户选的笔记文件夹要用它）：本地安装只需声明；**上架应用市场前要在开发者中心按受限权限申请**，官方写"申请后立即通过"（restricted-permissions，API 26.0.0）。上架时要做。
- `ohos.permission.MICROPHONE`（语音输入）是用户授权权限，要写使用理由；隐私政策里要写明用途。
- 商店素材（截图、分类、隐私政策、权限说明）：待做。上架前提材料以华为「上架前准备」官方页为准（该页官方知识 MCP 未收录，到时用浏览器核对）。
