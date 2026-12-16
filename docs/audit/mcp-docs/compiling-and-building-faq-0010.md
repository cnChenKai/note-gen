<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: alliance/document/cn/harmonyos-faqs/compiling-and-building-faq-0010; uri: https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/compiling-and-building-faq-0010; fetched: 2026-12-16T13:11:20.8389699+08:00 -->
# C/C++项目三方so库未打包入HAP问题排查

# C/C++项目三方so库未打包入HAP问题排查

**Q：C/C++项目依赖三方so时，在打包生成HAP后，发现三方so未打包到HAP中，如何解决？**

**A**：当前DevEco Studio对C/C++项目中第三方so文件的寻址方式存在限制。如果第三方so文件未打包到HAP中，请尝试修改so文件的引入方式。

1. 定义一个别名，例如jsbind_shared_lib_tracing，代表将要引入的三方so。
2. 使用SHARED IMPORT将三方so动态引入。
3. 使用IMPORTED_LOCATION定义引入的so文件位置。
4. 将定义的三方so声明给目标。 ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/6b/v3/JoHf8ndbQTGlnHJzJmrYiA/zh-cn_image_0000002794546783.png?HW-CC-KV=V1&HW-CC-Date=20261211T092745Z&HW-CC-Expire=31536000000&HW-CC-Sign=6960C983901ED84F5D8FA982BCE819850CB1F1D6CCBA9EABE4D388F319B80F7C "点击放大")

5. 再次打包生成HAP，确认三方so已打包到HAP中。