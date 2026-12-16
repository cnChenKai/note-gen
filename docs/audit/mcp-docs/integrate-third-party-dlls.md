<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: alliance/document/cn/harmonyos-guides/integrate-third-party-dlls; uri: https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/integrate-third-party-dlls; fetched: 2026-12-16T13:11:20.8375897+08:00 -->
# 三方动态链接库集成

# 三方动态链接库集成

## 概述

在实际项目中，业务功能可能由不同"团队/组织"提供，如：团队A开发功能编译生成so库，团队B引用so库进行后续开发。so库可以将项目的不同功能模块化，提升代码的复用性和工程的可维护性。团队开发过程中引用三方so库的场景可分为两种：

1. 在Native侧引用三方so库。
2. 在ArkTS侧引用三方so库。

下面针对这两种场景给出具体的实现方案。

## 在Native侧引用三方so库

按照实际开发场景可分为两部分：编译生成so库和在Native侧引用so库。

第一部分：开发功能函数，编译生成so库。具体操作可参考：[使用命令行CMake构建NDK工程](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-cmake)。

第二部分：在Native侧引用so库调用功能函数。可以采用如下两种方案：

* 方案一：通过编译动态链接库的方式引用。
* 方案二：通过调用dlopen的方式引用。

### 通过编译动态链接库的方式引用

**实现原理**

将so库加入到工程中，在Native侧使用CMake编译动态链接库，通过include引用头文件调用功能函数。

**开发步骤**

以引用一个加法计算so库为例，具体实现步骤如下：

1. 将第一部分生成的so库文件置于entry/libs对应的架构目录下，将其对应的头文件置于src/main/cpp目录下。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/6d/v3/TjaGSn86SnWAbHjqsNUMdw/zh-cn_image_0000002805986910.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=8886708F08022F209190CFFC722D13D576A5A9C0B6C72E067CCCCCBA9680C7B7)

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/cf/v3/BFJrVHuoTWqUFCwjX7LZdw/zh-cn_image_0000002834466593.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=90688A0D59AB59C81EC2D0F032B6C7698F2842FCAD54558F425DDED16A4F2A9A)
2. 修改src/main/cpp目录下CMakeLists.txt文件配置，使用target_link_libraries命令将需要预加载的加法so库链接到项目中。

   ```txt
   # Compile and link third-party SO libraries
   target_link_libraries(entry PUBLIC ${NATIVERENDER_ROOT_PATH}/../../../libs/${OHOS_ARCH}/libnativeAdd.so)
   ```

3. 在Native侧通过头文件引用加法so库。

       static napi_value NAPI_Global_nativeAdd(napi_env env, napi_callback_info info) {
           size_t argc = 2;
           napi_value args[2] = {nullptr};

           napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

           napi_valuetype valuetype0;
           napi_typeof(env, args[0], &valuetype0);

           napi_valuetype valuetype1;
           napi_typeof(env, args[1], &valuetype1);

           double value0;
           napi_get_value_double(env, args[0], &value0);

           double value1;
           napi_get_value_double(env, args[1], &value1);

           napi_value ret;
           napi_create_double(env, add(value0, value1), &ret);

           return ret;
       }

       // ...

       EXTERN_C_START
       static napi_value Init(napi_env env, napi_value exports) {
           napi_property_descriptor desc[] = {
               {"nativeAdd", nullptr, NAPI_Global_nativeAdd, nullptr, nullptr, nullptr, napi_default, nullptr},
               // ...
           napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
           return exports;
       }
       EXTERN_C_END

4. 在index.d.ts文件中导出Native侧提供的接口，在ArkTS侧进行结果验证。

   ```ts
   // Export the addition calculation APIs provided on the Native side
   export const nativeAdd: (a: number, b: number) => number;
   ```

   在ArkTS侧调用Native侧提供的接口进行加法计算。

   ```ts
   // Integrate the SO library on the Native side directly to complete the addition operation
   let result = testNapi.nativeAdd(Number(this.paramX), Number(this.paramY));
   ```

**图 1** 在Native侧通过编译动态链接库的方式引用so库完成加法运算效果展示

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/f9/v3/hbC2dfyFTeKMQfnLVq8yXw/zh-cn_image_0000002806146840.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=EA4699BC9B29CAB37FDCE845D5D78987E2B4414BB82231989E383F2C2B57A4EB)

### 通过调用dlopen的方式引用

**实现原理**

将so库加入到工程中，在ArkTS侧将so库的沙箱路径传递至Native侧，在Native侧使用dlopen解析so库调用功能函数。但是需要注意，该方案只能引用C语言编译模式生成的so库，因此用于生成so库的.h头文件需要用extern "C" {}包裹。

**开发步骤**

以引用一个减法计算so库为例，具体实现步骤如下：

1. 将第一部分生成的so库文件置于entry/libs对应的架构目录下。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/9b/v3/IEsyk-4QTEW7F97VNP6RxQ/zh-cn_image_0000002834386601.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=0F0B855DFDBF0B57A9B0A5FEF17D15BD6B23D8FF38F8CE69DC64B5270E58EACB)
2. 在ArkTS侧将so库的[应用沙箱目录](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/app-sandbox-directory)传递至Native侧。

   > 说明
   >
   > 此处需要使用so库的沙箱路径，而不是其真实路径。
   >
   > 为保障用户隐私安全，dlopen具有命名空间隔离能力，应用可以加载的动态库受到命名空间的限制。一般应用只能够加载应用安装包目录/data/storage/el1/bundle下的动态库，以及系统内置对外开放的动态库，若加载自定义路径动态库会报错：MUSL-LDSO bundlename E Open absolute_path library: check ns accessible failed, pathname libxxx.so namespace moduleNs_default。

   ```ts
   let projectPath = this.getUIContext().getHostContext()!.bundleCodeDir; // Get the project path
   let abiPath = deviceInfo.abiList === 'x86_64' ? 'x86_64' : 'arm64';
   let soLibPath = `${projectPath}/libs/${abiPath}/libnativeSub.so`;
   ```

3. 在Native侧引入dlfcn.h，通过调用dlopen解析so库实现减法计算。

       typedef double (*Sub)(double, double);
       static napi_value NAPI_Global_nativeSub(napi_env env, napi_callback_info info) {
           size_t argc = 3;
           napi_value args[3] = {nullptr};
           napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);
           double value0;
           napi_get_value_double(env, args[0], &value0);
           double value1;
           napi_get_value_double(env, args[1], &value1);
           size_t length = 0;
           napi_status status = napi_get_value_string_utf8(env, args[2], nullptr, 0, &length);
           if (status != napi_ok) {
               return nullptr;
           }
           char *path = new char[length + 1];
           std::memset(path, 0, length + 1);
           napi_get_value_string_utf8(env, args[2], path, length + 1, &length); // Get the SO library path information
           void *handle = dlopen(path, RTLD_LAZY);                              // Open a SO library and get the path
           napi_value result = nullptr;
           Sub sub_func = (Sub)dlsym(handle, "sub"); // Get the function named sub
           status = napi_create_double(env, sub_func(value0, value1), &result);
           delete[] path;
           dlclose(handle); // Remember to close the SO library
           if (status != napi_ok) {
               return nullptr;
           }
           return result;
       }

       EXTERN_C_START
       static napi_value Init(napi_env env, napi_value exports) {
           napi_property_descriptor desc[] = {
               // ...
               {"nativeSub", nullptr, NAPI_Global_nativeSub, nullptr, nullptr, nullptr, napi_default, nullptr}};
           napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
           return exports;
       }
       EXTERN_C_END

4. 在index.d.ts文件中导出Native侧提供的接口，在ArkTS侧进行结果验证。

   ```ts
   // Export the subtraction calculation interface provided by the Native side
   export const nativeSub: (a: number, b: number, path: string) => number;
   ```

   在ArkTS侧调用Native侧提供的接口进行减法计算。

   ```ts
   // Integrate the SO library on the Native side by dlopen to complete the subtraction operation
   let result = testNapi.nativeSub(Number(this.paramX), Number(this.paramY), soLibPath);
   ```

**图 2** 在Native侧通过调用dlopen引用三方so库完成减法运算效果展示

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/7b/v3/YYFOtaNCQNu1Py7hmXV1zQ/zh-cn_image_0000002805986912.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=227A4C04810CAA541B3045D732756C1CA0673C0C634A4079FC69F4A5612F1DC1)

## 在ArkTS侧引用三方so库

按照实际开发场景可分为两部分：生成适配Native的so库和在ArkTS侧引用so库。

第一部分：开发功能函数，编译生成so库并适配Native。具体操作可参考：[使用命令行CMake构建NDK工程](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-cmake)。

第二部分：在ArkTS侧通过配置模块动态依赖的方式引用so库。

### 通过配置模块动态依赖引用

**实现原理**

将so库和对应的Native侧接口文件加入到工程中，在工程中配置so库对应的模块动态依赖，在ArkTS侧通过import引入依赖接口调用so库。但是需要注意该方案只能引用适配Native的so库，因此在编译生成so库时需要实现功能函数并[向Napi注册其Native侧接口](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/use-napi-process#native侧方法的实现)，提供对应的Native侧接口文件index.d.ts和配置文件oh-package.json5。

**开发步骤**

以引用一个乘法计算so库为例，具体实现步骤如下：

1. 将第一部分生成的so库文件置于entry/libs对应的架构目录下。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/3a/v3/xakGoJNwRIulloKjRzM8sA/zh-cn_image_0000002834466595.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=C16CD7FE796875543DD5E063310AA91FC5DF7B85DE797BFC94EF039E6B5E7A2C)
2. 在src/main/cpp/types下新建目录并将so库模块src/main/cpp/types目录下的index.d.ts、oh-package.json5移动到该目录下。

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/f7/v3/HWyjbgDTQM6ITQYWpLLFuw/zh-cn_image_0000002806146842.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=D895BE414AE742A23C8E5A4E385A63E9798674C03E9354D5ACFF5CF25E3E0C29)
3. 在模块级oh-package.json5中声明乘法so库根目录路径。

   ```json5
   {
     // ...
     "dependencies": {
       // ...
       // The declared dependency name should match the name of the referenced SO library
       "libmultiply.so": "file:./src/main/cpp/types/libmultiply"
     }
   }
   ```

4. 在ArkTS侧使用import引用oh-package.json5中声明的依赖并进行结果验证。

   ```ts
   // Integrate the SO library that has been adapted to Native On the ArkTS side to complete the multiplication operation
   let result = multiplyNapi.multiply(Number(this.paramX), Number(this.paramY));
   ```

**图 3** 在ArkTS侧引用已经适配Native的三方so库完成乘法运算效果展示

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/51/v3/kCblQHMAR26QMg6cdku9Pg/zh-cn_image_0000002834386603.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=33E6757840B634349E2E0460EE34F0B3B2D6ED45F93F494D9344EAC0ED6323BC)

## 常见问题

### 如何在同一个工程中实现三方so库的编译和引用

可以在工程中创建两个Module，通过其中一个Module编译生成加法、减法和乘法运算so库，通过另外一个Module引用三方so库，进行结果验证。

**参考链接**

* [使用命令行CMake构建NDK工程](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-cmake)
* [在NDK工程中使用预构建库](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-prebuilts)

### 在集成三方so库时，.so库文件和.h头文件一定要置于上述方法的路径下吗

不一定。原则上.so库文件和.h头文件可以置于需要引用so库的工程目录的任意位置，但是需要在工程的CMakeLists.txt文件中修改文件配置。如：将add.h头文件和libnativeAdd.so库文件放置在entry的根目录下，需要在CMakeLists.txt文件中通过include_directories命令添加entry的根目录作为头文件路径，并修改target_link_libraries命令中需要预加载的加法so库的路径，才能保证so库链接成功。

**代码示例**

```text
# src/main/cpp/CMakeLists.txt
include_directories(${NATIVERENDER_ROOT_PATH}/../../..)
target_link_libraries(entry PUBLIC ${NATIVERENDER_ROOT_PATH}/../../../libnativeAdd.so)
```

### 在纯ArkTS工程中如何引用三方so库

纯ArkTS工程可以通过配置模块动态依赖的方式引用so库。但是需要注意，在引用过程中除了将已经适配Native的xxx.so库文件置于entry/libs对应的架构目录下外，还需要将编译三方so库时配套产生的libc++_xxx.so库文件置于该目录下。

**示例如下**

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ac/v3/GEs_El4jTkifptP65rRlgw/zh-cn_image_0000002805986914.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=F61E818B2E08F3C16672451983A9729F1D82F2689424C03BD30BDCB2351FD564)![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/8d/v3/0YAvcbYYRdGnsk1jdZ3fTQ/zh-cn_image_0000002834466597.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=9246BDC3BCE71AEE9EB89FC6B71DBF0E9E814150A814B654281E5AA346EEFBE2)

## 示例代码

* [实现动态链接库（.so）的引用](https://gitcode.com/harmonyos_samples/NativeSoIntegration)