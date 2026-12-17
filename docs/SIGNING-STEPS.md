# 请你做：给测试包申请签名（V-03 起需要）

用途：让测试包能装到华为云真机上。约 15 分钟。需要你登录华为开发者中心。

为什么要你做：这一步要登录你的华为账号，还要设一个签名口令。这两样只能你来。

## 先说结论

云调试**只收"发布（release）"签名的包**，不收调试包（华为云调试 FAQ 原文："当前不支持上传debug版本的应用包"）。所以下面申请的是**发布证书**和**发布 Profile**，不用登记设备。

## 步骤

1. **在本机生成密钥和请求文件**（一次）
   - 打开 PowerShell，运行：
     ```
     cd C:\Users\yxxck\Workspaces\NoteGen-Harmony
     .\tools\make-signing.ps1
     ```
   - 它会让你设一个口令（至少 8 位，含大小写字母、数字、符号中的两种以上），输两次。
   - 完成后会生成 `C:\Users\yxxck\Workspaces\NoteGen-Harmony\.signing\noteharmony.csr`。
   - 口令会加密存在本机 `.signing\keystore.pwd`，只有你的 Windows 账号能解开；之后我能用它自动签名。这些文件不会上传到 git。

2. **建应用**（华为开发者中心）
   - 打开 [华为开发者中心](https://developer.huawei.com/consumer/cn/)，登录，进入"开发与服务"。
   - 新建一个项目，再在项目里"添加应用"：平台选 **HarmonyOS**，类型选**应用**（不是元服务）。
   - 应用名称填 `轻萃`；包名填 `com.mubibai.jotbrew`（已定，工程里已改好）。**建好后包名不能再改。**
   - 如果网站提示这个包名已被占用，先别换别的名字，把提示告诉我。

3. **申请发布证书**
   - 进入"开发者管理" → 左侧"ID、证书和Profile" → "证书" → "新增证书"。
   - 证书类型选 **"发布证书"**，上传第 1 步的 `noteharmony.csr`。
   - 申请成功后点"下载"，把 `.cer` 文件放到 `C:\Users\yxxck\Workspaces\NoteGen-Harmony\.signing\`。

4. **申请发布 Profile**
   - 还是"ID、证书和Profile" → "Profile" → 右上角"添加"。
   - 应用选第 2 步建的应用，类型选 **"发布"**，证书选第 3 步的证书。
   - 下载 `.p7b` 文件，也放到 `C:\Users\yxxck\Workspaces\NoteGen-Harmony\.signing\`。

5. 告诉我"签名文件放好了"。

注：本机文件名里的 `noteharmony`（`.csr`、`.p12`）只是本机密钥的文件名，不是包名，不用改。第 1 步已在 12-16 15:19 做完，不用重做；证书请求文件与包名无关，换包名后照样能用。

## 之后我会做

- 用 `tools\sign-hap.ps1` 给测试包签名。
- 到需要上传和操作云真机时，再请你登录云调试页面；免费额度（每天 360 分钟，仅优惠机型）内用，超出前先问你。

## 三种设备要的签名不一样（2026-12-17 查）

| 设备 | 要什么包 | 现在有没有 |
|---|---|---|
| 本机模拟器 | **不签名**的 HAP（发布 Profile 签的包装不上） | 有（构建出来的 `entry-default-unsigned.hap`） |
| 华为云真机（云调试） | **发布**证书 + 发布 Profile 签的 HAP | 有（`.signing\` 里那套） |
| 你自己的手机（hdc 直装） | **调试**证书 + **调试** Profile 签的 HAP，而且 Profile 里要登记**这台手机的 UDID** | 没有，到那一步再申请 |

发布证书签的包**不能**直接装到你的手机上。官方说：只有调试 Profile 里加了对应 UDID 的设备才能装；发布签名的 `.app` 只能经应用市场/AGC 分发。

### 把轻萃装到你自己的手机上（M1 最后一步，约 20 分钟，要登录）

为什么要做这些：华为只允许"登记过的手机"装开发中的应用。登记的凭据是手机的 **UDID**（一串 64 位的字母数字，相当于手机的身份证号）。
你登记一次，再申请两份文件（调试证书、调试 Profile），我就能把应用装到你手机上。

要准备：你的华为手机、一根能传数据的 USB 线、这台电脑、能登录华为开发者中心的账号。

**第一部分：在手机上打开"USB 调试"（约 3 分钟）**

1. 手机打开「设置」→ 往下找到「系统」，看里面有没有「开发者选项」。
   - 没有的话：「设置」→「关于本机」→ 连续快速点 7 次「版本号」，直到提示「开启开发者模式」→ 点「确认开启」→ 输入锁屏密码。**手机会自动重启一次**，正常。
2. 重启后：「设置」→「系统」→「开发者选项」→ 打开「USB 调试」开关。
3. 用 USB 线把手机连到电脑。手机上弹出「允许 USB 调试？」→ 点「允许」。
4. 告诉我"手机连好了"。我在电脑上运行 `.\tools\phone-install.ps1 -Udid`，把屏幕上显示的 UDID 发给你（UDID 只在这一步用，不会写进代码库）。

**第二部分：在华为开发者中心登记手机、申请两份文件（约 15 分钟）**

打开 [HarmonyOS 开发者中心](https://developer.huawei.com/consumer/cn/hdc-console)，登录，点顶部「开发者管理」。左边菜单里找到「ID、证书和Profile」，下面有「证书」「设备」「Profile」三项。

5. **登记手机**：点「设备」→ 右上角「添加设备」→ 填写：
   - 名称：随便起，比如 `我的手机`
   - 类型：选「手机」
   - UDID：粘贴我发给你的那串
   - 点「提交」。（每个账号每年最多登记 100 台。）
6. **申请调试证书**：点「证书」→「新增证书」→ 填写：
   - 证书名称：比如 `jotbrew-debug`
   - 证书类型：选 **「调试证书」**（不是发布证书）
   - 选取证书请求文件（CSR）：选 `C:\Users\yxxck\Workspaces\NoteGen-Harmony\.signing\noteharmony.csr`（就是申请发布证书时用的那个，不用重做）
   - 点「提交」。成功后在列表里这一行点「下载」，得到一个 `.cer` 文件。
   - 每个账号最多 3 个调试证书。实名认证过的账号，调试证书有效 1 年（没实名只有 14 天）。
7. **申请调试 Profile**：点「Profile」→ 右上角「添加」→ 填写：
   - 应用名称：选「轻萃」（包名会自动填成 `com.mubibai.jotbrew`）
   - Profile 名称：比如 `jotbrew-debug`
   - 类型：选 **「调试」**
   - 选择证书：点「选择」，选第 6 步的调试证书
   - 选择设备：点「选择」，勾上第 5 步登记的手机
   - 下面的「申请权限」不用动（M1 没用受限权限）
   - 点右上角「添加」。成功后在列表里这一行点「下载」，得到一个 `.p7b` 文件。
8. **放文件**：在 `C:\Users\yxxck\Workspaces\NoteGen-Harmony\.signing\` 里新建文件夹 `debug`，把第 6 步的 `.cer` 和第 7 步的 `.p7b` 放进去。
   这两个文件不会上传到 GitHub（`.gitignore` 已排除）。
9. 手机保持连着电脑，告诉我"调试文件放好了"。

**之后我来做**：用调试证书签一份包（`.\tools\sign-hap.ps1 -Kind debug`），装到你手机上并打开（`.\tools\phone-install.ps1 -Hap ...`）。
装好后请你随手试一下：点下面的「写作」→ 右上角「新建笔记」→ 起个名字 → 写几句中英文 → 按返回键 → 把应用从后台划掉再打开，看看笔记还在不在。

注意：同一个包名在手机上从发布签名换成调试签名（或反过来）时，要先卸载，或者把 versionCode 调高（华为账号 FAQ 原文："调试证书切换为发布证书或发布证书切换为调试证书，需要升级应用的版本号"）。你的手机上没装过轻萃，第一次装不受影响。

## 依据（华为官方，经官方知识 MCP 读取）

- 模拟器能装未签名包、装不了"发布"类型 Profile 的包：Ability Kit 简介·模拟器支持情况 <https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/abilitykit-overview>；"使用模拟器和预览器调试无需配置签名信息"：<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/application-dev-overview>
- 调试 Profile 里有 UDID 的设备才能装、`.app` 不能本地装：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-releasefaq-0000001110342644>、<https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/app-debugging-faq-0009>
- 注册设备（UDID，`hdc shell bm get --udid`，每年 100 台）：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-device-0000001946142249>
- 申请调试证书（每账号 3 个；实名 1 年、未实名 14 天）：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-debugcert-0000001914263178>
- 申请调试 Profile：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-debugprofile-0000001914423102>
- 三篇整篇缓存在 `docs/audit/mcp-docs/`（2026-12-17 经官方知识 MCP 取得）；开发者选项与 USB 调试的步骤来自「使用DevTools工具调试前端页面」web-debugging-with-devtools。
- 开发者模式与 USB 调试：<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/web-debugging-with-devtools>
- 调试/发布签名切换要升 versionCode：<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/account-faq-1>
- 云调试 FAQ（只收 release 包；线上有直屏手机、折叠屏手机、平板）：<https://developer.huawei.com/consumer/cn/doc/AppGallery-connect-Guides/agc-clouddebug-faq-0000001058073610>
- 命令行生成密钥、证书请求文件与签名（hap-sign-tool）：<https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-hmos-command-line-building-app>
- 申请发布证书：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-releasecert-0000001946273961>
- 申请发布 Profile：<https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-releaseprofile-0000001914714796>
