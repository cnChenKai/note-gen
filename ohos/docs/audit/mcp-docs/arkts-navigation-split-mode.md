<!-- source: huawei-dev-knowledge MCP getDocumentsById; name: alliance/document/cn/harmonyos-guides/arkts-navigation-split-mode; uri: https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-navigation-split-mode; fetched: 2026-12-16T13:13:33.0146915+08:00 -->
# Navigation分栏开发

# Navigation分栏开发

[Navigation](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation)作为一个容器组件，提供了两种布局样式：单栏布局、分栏布局。分栏布局一般适用于宽屏设备，在分栏布局下，导航栏（navBar）会固定显示， 子页面（NavDestination）通过导航控制器（NavPathStack）切换显示， 在导航栏和子页面之间有一条分割线， 可以通过分割线拖拽控制左右显示的比例。架构图详见[Navigation基础架构介绍](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-navigation-architecture)。

## 分栏相关接口介绍

### mode

[mode](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#mode9)属性用于控制Navigation的显示模式，有四种模式：单栏，分栏，自适应，根据高宽比自适应。

**图1** 单栏（NavigationMode.Stack）效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ea/v3/9kZ65MZSQ5yhthXMgxkPNg/zh-cn_image_0000002834384543.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=6C22E6DBEBD0D87C0A8592D7E9F60B7DA0B150D3E6AA67D425815720F0B22477)

**图2** 分栏（NavigationMode.Split）效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/5e/v3/GvyiRJBtQcil3G-rLyLKlg/zh-cn_image_0000002805984850.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=BDB95E65C9FAAAD07E5F20D7D98CBE67D5E3228445E1C4F61E4F3A1DFA4EEE0E)

**图3** 自适应（NavigationMode.Auto）效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/23/v3/OnIYx63qTV6DVw_RjJ7AMw/zh-cn_image_0000002834464537.gif?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=8E23F0C2DC5B2747C72F31665F41F9BCD7CBAA39B8C4250EA30C6641244BBB7D)

**图4** 根据高宽比自适应（NavigationMode.AUTO_WITH_ASPECT_RATIO）效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/91/v3/Cm1kzLkIRpWPQA0lkjKR3g/zh-cn_image_0000002806144786.gif?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=A8BC12BC2864E56E3F6B37B85ACA6558B6152F04349DC4C691FD13C9A6321033)

### navBarPosition

[navBarPosition](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#navbarposition9)用于控制导航栏显示的位置，用navBarPosition控制导航栏显示位置时，会被系统语言所影响。比如，在以汉语、英语为代表的LTR语言体系下，NavBarPosition.Start指代的是导航栏出现在左侧，而在以阿拉伯语为代表的RTL语言体系下，NavBarPosition.Start则指代导航栏出现在右侧。类似的效果也出现在NavBarPosition.End上。

**NavBarPosition.Start**

**图5** 系统语言为LTR时NavBarPosition.Start效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ce/v3/wSUFxWTjQhaInO-0UmRqUg/zh-cn_image_0000002834384545.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=E72E378E0B4D4370CA4EB29EC540BE607276A74E0FBFCC1B2EBD31E4A97F95A8)

**图6** 系统语言为RTL时NavBarPosition.Start效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/2f/v3/zly7iqnpTDOEgBb07SaouQ/zh-cn_image_0000002805984852.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=C587FDDE9680CB9DEA1066470D0108BB649D6B0781EBC74ADBD3BF8F00978A21)

**NavBarPosition.End**

**图7** 系统语言为LTR时NavBarPosition.End效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/5f/v3/4IK9rsOFTemh4dKE12CLsw/zh-cn_image_0000002834464539.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=90DC8EE36BBF5BF6F5976C8EA93587ED37072A4452FBBAC05F67513F89EAD30F)

**图8** 系统语言为RTL时NavBarPosition.End效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/96/v3/qI7yvQ5HRYSr1jANxWZWkQ/zh-cn_image_0000002806144788.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=6C0BCCBE782CA20875C52A78E631EA173DFB209727E3148B2493B67F0F026E73)

### enableDragBar

[enableDragBar](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#enabledragbar14)用于控制是否显示分栏的拖动按钮。

**图9** enableDragBar为false效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/ba/v3/Hcoqq9TDQ7SeYoSSphubug/zh-cn_image_0000002834384547.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=C2A9549B597DB3629D40CE9EEC51DD8CDDA45F586A119D356F1A1E89E18BE39D)

**图10** enableDragBar为true

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/0c/v3/rRo1y2UXRsuE0oKpNFlIsw/zh-cn_image_0000002805984854.png?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=6A8719B0E94C029C237CB4F844F0FB52E37D3E191E816235954B3AECDB04FB43)

### navBarWidth

[navBarWidth](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#navbarwidth9)用于控制导航栏的宽度。

### navBarWidthRange

[navBarWidthRange](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#navbarwidthrange10)用于设置导航栏宽度可调整的范围。

### minContentWidth

[minContentWidth](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#mincontentwidth10)用于控制分栏子页的最小宽度；分栏模式导航栏和子页中间会有一个分割线，在可调范围内，用户可以通过拖动分割线来调整导航栏和子页的显示大小。

### hideNavBar

[hideNavBar](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#hidenavbar9)用于控制导航栏的显示状态，默认值为false。如果同时将mode配置为NavigationMode.Split且hideNavBar设置为true，则实际效果会显示为单栏。

### enableModeChangeAnimation

[enableModeChangeAnimation](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#enablemodechangeanimation15)用于控制是否开启单双栏切换的动画，默认开启。

### splitPlaceholder

[splitPlaceholder](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation#splitplaceholder20)用于设置分栏模式下内容区的默认占位页。分栏模式在默认情况下，栈中没有页面时内容区展示空白，可使用此接口设置此区域的UI布局。

需要注意的是，占位页仅作为UI展示页，仅分栏模式空栈的情况下才展示，不受路由栈管理也不可获焦和响应事件。

## 分栏开发示例

以开发一个新闻app的demo来演示如何使用Navigation分栏相关接口。

1. 新闻主页内容会放到左侧NavBar中，其中内容是一个新闻列表，用户点击每一条新闻标题时，右边会push一个详情页，用来展示新闻的信息。

2. 给左侧NavBar设置一个宽度范围，右侧子页区域也设置一个最小宽度。

配置的路由表：

```json
{
  "routerMap": [
    {
      "name": "NewsDetail",
      "pageSourceFile": "src/main/ets/pages/navigation/splitmode/NewsDetail.ets",
      "buildFunction": "NewsDetailPageBuilder",
      "data": {
        "description": "this is NewsDetail"
      }
    }
  ]
}
```

子页代码：

```TypeScript
// 自定义的参数类型，用于在push页面时给子页传递参数
export class NewsItem {
  public title: string;
  public overview: string;
  public content: string;

  constructor(title: string, overview: string, content: string) {
    this.title = title;
    this.overview = overview;
    this.content = content;
  }
}

@Builder
export function NewsDetailPageBuilder() {
  NewsDetail()
}

@Component
struct NewsDetail {
  @State title: string = '';
  @State content: string = '';

  build() {
    NavDestination() {
      Column() {
        Text(this.content)
      }
    }
    .title(this.title)
    .backgroundColor('#fff6e3c8')
    .onReady((ctx: NavDestinationContext) => {
      // 在onReady生命周期拿到传来的页面参数
      let param = ctx.pathInfo.param as NewsItem;
      this.title = param?.title;
      this.content = param?.content;
    })
  }
}
```

主页代码：

```TypeScript
import { NewsItem } from './NewsDetail'

@Component
struct NewsHome {
  private newsItemArray: Array<NewsItem> = [];
  private stack: NavPathStack | undefined = undefined;

  aboutToAppear(): void {
    // 这里省略了从网络获取新闻信息的过程
    for (let i = 0; i < 50; i++) {
      this.newsItemArray.push(new NewsItem(`新闻标题${i + 1}`, `新闻概述${i + 1}`, `新闻详情${i + 1}`))
    }
    let info = this.queryNavigationInfo();
    this.stack = info?.pathStack;
  }

  build() {
    List() {
      ForEach(this.newsItemArray, (item: NewsItem, index: number) => {
        ListItem() {
          Column() {
            Text(`${item.title}`).margin(15).fontSize(25).fontColor(Color.Black)
            Text(`${item.overview}`).fontSize(13).fontColor(Color.Gray)
          }.margin({bottom: 15}).backgroundColor('#eeeeee').width('100%')
          .borderRadius(15).height(120).onClick(() => {
            // 用户点击某一个新闻标签时，就在右侧子页区域push一个NavDestination页面，用来展示新闻详情
            this.stack?.pushPath({name: 'NewsDetail', param: item})
          })
        }.width('100%')
      }, (item: NewsItem, index: number) => {
        return item.title;
      })
    }.width('100%').height('100%').padding(15)
  }
}

@Entry
@Component
struct Index {
  private stack: NavPathStack = new NavPathStack();
  @State navWidth: number = 100;

  build() {
    RelativeContainer() {
      Navigation(this.stack) {
        NewsHome().width('100%').height('100%')
      }
      .mode(NavigationMode.Split)
      .enableDragBar(true)
      .hideNavBar(false)
      .navBarWidthRange([100, 700]) // 指定NavBar区域的宽度范围
      .minContentWidth(100) // 指定子页区域的最小宽度
      .hideTitleBar(true)
      .hideToolBar(true)
      .height('100%')
      .width(`${this.navWidth}%`)
      .alignRules({
        top: { anchor: '__container__', align: VerticalAlign.Top },
        left: { anchor: '__container__', align: HorizontalAlign.Start }
      })
    }
  }
}
```

**图11** 运行效果

![](https://contentcenter-vali-drcn.dbankcdn.cn/pvt_2/DeveloperAlliance_scene_100_1/76/v3/qPqOSGP6REqw2lt1zV8KWw/zh-cn_image_0000002834464541.gif?HW-CC-KV=V1&HW-CC-Date=20261215T061731Z&HW-CC-Expire=31536000000&HW-CC-Sign=636291269189324A4C250EB7D98FB1960672DB711723D366A28967330C7C261C)