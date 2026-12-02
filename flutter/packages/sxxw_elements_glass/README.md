# sxxw_elements_glass

可选的 Flutter 玻璃主底栏扩展，提供 `SxxwLiquidGlassTabBar` 和 `SxxwLiquidGlassTab`。用户本次确认 MainTabBar 指主底栏使用场景，指定参考为 `ALiquidGlassTabBar`；不另建一份普通 MainTabBar 类。

本包依赖现有 sxxw_theme 及公开第三方 liquid_glass_widgets 1.17.2，不依赖 core sxxw_elements、不带私有 hosted 源。**第三方 iOS plugin 要求 iOS 15.0**。与 core 分包，避免把 plugin 或该系统下限传给只使用原 P0 的宿主。Flutter 声明仍为 >=3.41，Dart >=3.11 <4。

## 接入

```yaml
dependencies:
  sxxw_elements_glass:
    path: /path/to/packages/flutter/packages/sxxw_elements_glass
```

```dart
import 'package:flutter/material.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SxxwLiquidGlassTabBar.initialize();
  runApp(const HostApp());
}

// 宿主的 build 中：
Scaffold(
  extendBody: true,
  body: contentFromHost,
  bottomNavigationBar: SxxwLiquidGlassTabBar(
    selectedIndex: selected,
    onSelected: selectFromHost,
    tabs: const [
      SxxwLiquidGlassTab(icon: Icon(Icons.home_outlined), label: '首页'),
      SxxwLiquidGlassTab(icon: Icon(Icons.explore_outlined), label: '浏览'),
    ],
  ),
);
```

宿主持有当前下标、页面、重选处理、路由、正文避让和安全区策略。组件只报告 onSelected，包含再次选择当前项；外部值更新不发送用户事件。tabs 复制为不可变列表，空列表、空语义文案和越界 selectedIndex 在 release 同样拒绝。

显式 Theme 的 ColorScheme 继续接收现有 sxxw_theme 的品牌、表面和内容角色映射；未提供 Theme 时使用 SxxwTheme 默认。字体、文字缩放、方向与辅助功能通过 Flutter 和第三方包机制传递。这里是第三方 Flutter shader 玻璃效果，不是 UIKit 原生 Liquid Glass。

## 保留的参考配方

| 范围 | 值 |
| --- | --- |
| 外形 | classic / standard；栏高64，水平/垂直留白各20；extent104 |
| 内容 | icon24，label11，magnification1.15 |
| 指示器 | classicIndicator；方向性 expansion 水平12、垂直8 |
| 玻璃 | thickness30、blur3、chromaticAberration.3、refractiveIndex1.59、saturation.7 |
| 光线 | lightIntensity 暗.22/亮.3，ambientStrength.12 |
| 颜色 | surface tint 暗.06/亮.1，onSurface 指示器.06、交互高光.04，glowOpacity.2；选中品牌色 |

initialize 保留参考的标准 shader 预热调用，不启用性能监控、不启动业务服务。应在 runApp 前等待；catalog 的两个普通入口已接入初始化，独立页面也在挂载玻璃前等待准备完成。

## 来源与当前状态

本次用户允许直接迁移相关 Flutter 源码，适配 `a_elements` 的 ALiquidGlassTabBar；来源快照、专有标记及第三方 MIT 许可分别见 [来源记录](THIRD_PARTY_NOTICES.md)。未复制业务 Tab 文案、交易组件、品牌资产或私有依赖。

包级6项测试及flutter analyze已通过：参数/两种明暗、范围与语义名称校验、选择/重选、窄屏大字RTL/减少动画/卸载、拒绝drag后实际指示器目标及选中语义归回宿主下标，以及无Theme/系统暗色时的默认Theme一致性。无Theme时把默认SxxwTheme实际包进玻璃子树，使参数与brightnessResolver一致。catalog普通与navigation测试入口通过iOS arm64模拟器构建（串行jobs1）；iOS26.2原生5组定向通过，包含实际指示器拒绝回位、中文/暗色RTL、宿主预览页面与原生插件API降级。

原生首场景探针在initialize之后只pump一次，等待相同engine frame的raster timing，再保持onlyPumps捕获原生窗口PNG。实际Dart draw从1到2，截图/像素读取后仍为2；背景RGBA为49/93/129/255、玻璃内83/110/131/255。它证明首个已提交玻璃场景的保持截图，不能外推App启动屏、首个显示vsync、持续帧率或所有机型无闪。首轮过早截图得到测试占位图，第二轮因测试自己的语义句柄释放时机失败；只修正fixture同步与清理，原颜色和绘制次数断言保持，最终5/5通过。证据见 `/tmp/sxxw-flutter-navigation-native/`；声明iOS15不等于在iOS15运行过。
