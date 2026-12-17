<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: alliance/document/cn/harmonyos-guides/build-with-ndk-cmake; uri: https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/build-with-ndk-cmake; fetched: 2026-12-16T13:09:21.1277339+08:00 -->
# 使用命令行CMake构建NDK工程

# 使用命令行CMake构建NDK工程

在很多复杂应用工程中，C++代码工程是通过CMake等构建系统以命令行方式来编译构建的，接下来介绍如何把已有的CMake工程切换到HarmonyOS工具链中，从而使用命令行CMake构建该工程。

## 获取NDK开发包

1. 通过下载command line tools获取NDK开发包。

   先下载command line tools并解压完成，NDK开发相关工具位于$command line tools解压目录/sdk/default/openharmony/native路径下。
2. 通过安装DevEco Studio获取NDK开发包。

   先下载并安装完成DevEco Studio，NDK开发相关工具位于$DevEco Studio安装目录/sdk/default/openharmony/native路径下。

### 配置环境变量

如果只是在DevEco Studio中使用，跳过以下步骤：

1. 将NDK自带的CMake编译工具添加到环境变量中。

   * 配置 linux 系统下环境变量

     ```shell
     # 打开.bashrc文件
     vim ~/.bashrc
     # 在文件最后添加cmake路径，该路径是自己的放置文件的路径，之后保存退出
     export PATH=${实际SDK路径}/native/build-tools/cmake/bin:$PATH
     # 在命令行执行source ~/.bashrc使环境变量生效
     source ~/.bashrc
     ```

   * 配置 mac 系统下环境变量

     ```shell
     #在当前用户目录下，打开 .bash_profile 文件，文件如果不存在，创建即可
     vim ~/.bash_profile
     #在文件最后添加 cmake 路径，该路径是自己的放置文件的路径，之后保存退出
     export PATH=${实际SDK路径}/native/build-tools/cmake/bin:$PATH
     #在命令行执行 source ~/.bash_profile 使环境变量生效
     source ~/.bash_profile
     ```

   * 配置 windows 下的环境变量

     右键点击我的电脑，在下拉框中选择【属性】，然后点击【高级系统设置】，进入【环境变量】，找到【Path】并点击【编辑】，接着点击【新建】添加路径，保存后退出。其中添加的路径为SDK目录下的 native\build-tools\cmake\bin。最后打开cmd（若下一步不能够实现，请重启电脑尝试）。

     ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ad/v3/KeM5TypbShaAAeVZjsxrsg/zh-cn_image_0000002805986900.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=B376E169BABB764D3FA18CA5D09312693DCBC72EEA2BC90D0CCFBF4E8102CCC9)

     打开命令框，输入cmake.exe -version，命令行正确回显cmake的版本号，说明环境变量配置完成。

     ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ac/v3/wb0O-DcBTBa-aX44wKxuGQ/zh-cn_image_0000002834466583.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=06FB158C6446B09CCAEED6847C40592CCEAD13DFD0DCB2CD04F2185728727146)
2. 查看CMake默认路径。

   * linux 和 mac 系统环境下

     ```shell
     #在命令行输入which命令查询当前CMake所在路径
     which cmake
     #结果路径与前面配置的环境变量一致
     ~/ohos-sdk/ohos-sdk/linux/native/build-tools/cmake/bin/cmake
     ```

   * windows 系统环境下，cmake 安装路径为自己所配置的环境变量路径

     通过 我的电脑->高级系统设置->环境变量->在 Path 对象中查看

## 使用NDK开发包编译Native程序

应用开发者可以通过NDK开发包快速开发出Native动态库、静态库与可执行文件。NDK开发包提供CMake编译构建工具脚本，下面通过编写一个C/C++ demo工程来演示适配过程。

### demo工程内容

下面是一个CMake的demo工程，包含include和src两个目录。include目录存放库的头文件；src目录存放全部源码，其中sum.cpp实现算法，hello.cpp是调用算法的主入口文件。该工程的目标是编译出一个可执行程序和一个算法动态库。

**demo目录图**

```txt
demo
  ├── CMakeLists.txt
  ├── include
       └── sum.h
  └── src
       ├── CMakeLists.txt
       ├── sum.cpp
       └── hello.cpp
```

**根目录CMakeLists.txt内容**

```txt
# 指定CMake的最小版本
CMAKE_MINIMUM_REQUIRED(VERSION 3.16)

# 工程名称，这里我们就叫HELLO
PROJECT(HELLO)

#添加一个子目录并构建该子目录。
ADD_SUBDIRECTORY(src)
```

**内部CMakeLists.txt内容**

```txt
SET(LIBHELLO_SRC hello.cpp)

# 设置编译参数
SET(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -O0")
 
# 设置链接参数，具体参数可以忽略，纯粹为了举例
SET(CMAKE_EXE_LINKER_FLAGS "${CMAKE_EXE_LINKER_FLAGS} -Wl,--emit-relocs --verbose")

# 添加一个libsum动态库目标，编译成功会生成一个libsum.so
ADD_LIBRARY(sum SHARED sum.cpp)

# 生成可执行程序，添加一个Hello的可执行程序目标，编译成功会生成一个Hello可执行程序
ADD_EXECUTABLE(Hello ${LIBHELLO_SRC})

# 指定Hello目标include目录路径
TARGET_INCLUDE_DIRECTORIES(Hello PUBLIC ../include)

# 指定Hello目标需要链接的库名字
TARGET_LINK_LIBRARIES(Hello PUBLIC sum)
```

**源码内容**

hello.cpp源码

    #include <iostream>
    #include "sum.h"

    int main(int argc,const char **argv)
    {
        std::cout<< "hello world!" <<std::endl;
        int total = sum(1, 100);
        std::cout<< "Sum 1 + 100=" << total << std::endl;
        return 0;
    }

sum.h源码

    int sum(int a, int b);

sum.cpp源码

    #include <iostream>
        
    int sum(int a, int b)
    {
        return a + b;
    }

### 编译构建demo工程

**linux 和 mac 系统环境下**

在工程目录的模块目录下，创建build目录，用来放置CMake构建时产生的中间文件。注意：ohos-sdk是下载下来的SDK的根目录，开发者需要自行替换成实际的下载目录。

1. 采用OHOS_STL=c++_shared动态链接c++库方式构建工程，如不指定，默认采用c++_shared；OHOS_ARCH参数可根据系统架构来决定具体值，例如当OHOS_ARCH=armeabi-v7a会编译32位动态库，而当OHOS_ARCH=arm64-v8a会编译64位动态库。

   ```shell
    mkdir build && cd build
    cmake -D OHOS_STL=c++_shared -D OHOS_ARCH=arm64-v8a -D OHOS_PLATFORM=OHOS -D CMAKE_TOOLCHAIN_FILE={ohos-sdk}/linux/native/build/cmake/ohos.toolchain.cmake ..
    cmake --build .
   ```

2. 采用OHOS_STL=c++_static静态链接c++库方式构建工程，当OHOS_ARCH=armeabi-v7a会编译32位静态库，而当OHOS_ARCH=arm64-v8a会编译64位静态库。

   ```shell
    mkdir build && cd build
    cmake -D OHOS_STL=c++_static -D OHOS_ARCH=arm64-v8a -D OHOS_PLATFORM=OHOS -D CMAKE_TOOLCHAIN_FILE={ohos-sdk}/linux/native/build/cmake/ohos.toolchain.cmake ..
    cmake --build .
   ```

   命令中，OHOS_ARCH与OHOS_PLATFORM两个变量最终会生成clang++的--target命令参数，在此例子中就是--target=arm-linux-ohos和--march=arm64-v8a两个参数。

   CMAKE_TOOLCHAIN_FILE指定了toolchain文件，在此文件中默认给clang++设置了--sysroot={ndk_sysroot目录}，告诉编译器查找系统头文件的根目录。

> 注意
>
> 动态链接在运行时加载库文件，能有效节省磁盘空间和内存，但也增加运行时加载开销，略微影响启动性能。静态链接则将库代码直接嵌入可执行文件，启动快，但生成的文件体积更大，适合对启动性能敏感或运行环境受限的场景，不适用于对磁盘空间敏感的应用或设备。

**windows系统环境下**

在windows下使用cmake进行编译，与linux下不同的是，使用cmake要加入参数 -G 选择使用的生成器，直接回车会列出下面的生成器。

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/4d/v3/dJxsn6zQQEKLSRwzWVsqNg/zh-cn_image_0000002806146830.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=4669E95F33356C3F494DD45E6137BBF5371AC85F79414727B7C58DC8AA593829)

这里使用的是cmake .. -G "Ninja" 引号里面跟的参数就是上图查看的环境所支持的生成器，这里ndk中自带的生成器是Ninja。

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/f8/v3/ERH7j0QpRUOOAaCS3wUg3A/zh-cn_image_0000002834386591.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=065FDB2CE40DAECA61FE9DB400046F6984FA56362B7AA2FC6FF15C4E96EB82AC)

1. 同样在工程目录的模块目录下创建 build 文件夹，进入build目录并执行以下指令：

   ```shell
    F:\windows\native\build-tools\cmake\bin\cmake.exe -G "Ninja" -D OHOS_STL=c++_shared -D OHOS_ARCH=arm64-v8a -D OHOS_PLATFORM=OHOS -D CMAKE_TOOLCHAIN_FILE=F:\windows\native\build\cmake\ohos.toolchain.cmake ..
   ```

   > 注意
   >
   > 如需debug调试，增加参数 -D CMAKE_BUILD_TYPE=Debug；cmake路径和编译工具链ohos.toolchain.cmake路径都是下载好的ndk路径。

   执行结果如下图：

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/86/v3/NJ-1qm-NSUqZYx3Ew5qipg/zh-cn_image_0000002805986902.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=CC76232F69FD609BFBFBCCEAB5CA1791BDDD2ABB9F3CC6CD18B18D7CBE43E8B5)

   这里生成的build.ninja文件就是我们需要的。
2. 执行ninja命令编译生成目标文件，产物位置如下图所示：

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/7a/v3/J-Qw6U3-QXunUGqhawLQcw/zh-cn_image_0000002834466585.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=EE03B7CE0DAE343A6B17BC33CEE5E6E623A270A6F12F6EFB8C015ECE728EF611)

   ninja -f build.ninja 或者用 cmake --build . 执行结果如下：

   ![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/45/v3/5KE3oH69SXOhuGWPXLCg3w/zh-cn_image_0000002806146832.png?HW-CC-KV=V1&HW-CC-Date=20261215T061715Z&HW-CC-Expire=31536000000&HW-CC-Sign=027377E3175C76AF6E268400A3DA1F2776DBEEA060CDFD9C952713A4C39C771F)

   编译生成的可执行文件位于创建的build目录下的src目录中。