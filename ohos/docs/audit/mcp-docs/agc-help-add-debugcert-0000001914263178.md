<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: alliance/document/cn/app/agc-help-add-debugcert-0000001914263178; uri: https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-debugcert-0000001914263178; fetched: 2026-12-17T21:41:07.8411602+08:00 -->
# 申请调试证书

# 申请调试证书

证书是为HarmonyOS应用/元服务配置签名信息的数字证书，可保障软件代码完整性和发布者身份真实性。证书格式为.cer，包含公钥、证书指纹（即证书的摘要信息）等信息。

根据使用场景的不同，证书分为调试证书、发布证书两种：

* 调试证书：调试证书用于应用/元服务调试场景。如果您只需要使用一台调试设备，并且业务支持自动签名，建议使用DevEco Studio提供的[自动签名](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-signing-auto)，此时无需获取调试证书。如果您使用多台调试设备或者会在断网情况下调试，则需要手动签名，此时您需要申请、下载调试证书。
* [发布证书](https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-releasecert-0000001946273961)：发布证书用于应用/元服务发布的场景。当需要发布应用/元服务至华为应用市场时，您需要申请、下载发布证书，用于后续打包正式发布包。

> 说明
>
> 每个账号最多可申请3个调试证书。

## 前提条件

* 您已准备好[证书请求文件](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/ide-signing-manual#section1245916381106)。
* 您的账号角色已[获取"访问调试类证书"权限](https://developer.huawei.com/consumer/cn/doc/app/team-account-guide-0000002735960448#ZH-CN_TOPIC_0000002735960448__zh-cn_topic_0000002752529227_li554810202712)。

## 操作步骤

1. 登录[HarmonyOS 开发者中心](https://developer.huawei.com/consumer/cn/hdc-console)，进入"开发者管理"页面。
2. 左侧导航栏选择"ID、证书和Profile > 证书"，进入"证书"页面，点击"新增证书"。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/3c/v3/qblvqTkuS5mU60DShAaV4g/zh-cn_image_0000002748623089.png?HW-CC-KV=V1&HW-CC-Date=20261215T102230Z&HW-CC-Expire=31536000000&HW-CC-Sign=063CAB6B214D7F189056453A8C7A02E8EFA41754C0D690D8BE8B3E46AC86D1E2)

3. 在弹出的"新增证书"窗口填写要申请的证书信息，点击"提交"。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/7b/v3/kYAGnFAXS22-y5lxCJNRfQ/zh-cn_image_0000002748701751.png?HW-CC-KV=V1&HW-CC-Date=20261215T102230Z&HW-CC-Expire=31536000000&HW-CC-Sign=CEB0B5722912B6AC50E2B78D8D85BC1FEAF50508F838D316D831ED6595C602F2)

   |参数|说明|
   |:------------|:-----------------|
   |证书名称|自定义证书名称，不超过100个字符。|
   |证书类型|选择"调试证书"。|
   |选取证书请求文件（CSR）|上传准备好的证书请求文件。|

4. 证书申请成功后，"证书"页面展示证书名称等信息。点击"下载"，将生成的证书保存至本地，供后续调试签名使用。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/84/v3/0JBK_QjmRleixOPbV86vdg/zh-cn_image_0000002748621835.png?HW-CC-KV=V1&HW-CC-Date=20261215T102230Z&HW-CC-Expire=31536000000&HW-CC-Sign=13E17E69DFF3CBD73967C0D899A46614CB10A032C86B243249CE515B5D80154C)

   > 注意
   > * 目前实名认证开发者的调试证书有效期为1年，未实名开发者的调试证书有效期为14天。若调试过程中出现应用启动被拦截、提示应用过期等问题，可优先排查是否为调试证书过期导致，证书过期后将无法正常完成调试签名。
   > * 在调试阶段，如果您更新调试证书，则需要[同步更新调试Profile](https://developer.huawei.com/consumer/cn/doc/app/agc-help-add-debugprofile-0000001914423102)，如果您[配置了公钥指纹](https://developer.huawei.com/consumer/cn/doc/app/agc-help-signature-info-0000001628566748)，也需要同步做更新。
   > * 若证书状态变为"失效"或"已吊销"，表示当前证书已不可用，且通过此证书申请的Profile也会全部失效或吊销。您需要重新申请证书与Profile。
   > * 证书一旦废除将不可恢复，且通过此证书申请的Profile也会全部失效，请谨慎操作。