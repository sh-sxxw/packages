# Flutter packages

当前实现 `packages/sxxw_theme` 与依赖它的 `packages/sxxw_elements` P0/P1 通用控件，示例位于 `examples/catalog`。P1 覆盖见 [Flutter P1 验收记录](P1_VALIDATION.md)。route、交易控件未实现。运行时没有私有 hosted 源、字体下载或业务包。

最低声明为 Flutter 3.41、Dart 3.11；本次工具链为 Flutter 3.47.7 / Dart 3.13.5。示例提供 Android、iOS、Web 工程，不表示三者已经完成设备验收。

```sh
cd packages/sxxw_theme
flutter pub get
flutter analyze
flutter test
cd ../../examples/catalog
flutter pub get
flutter run
```

theme API、作用域和存储契约见[theme](packages/sxxw_theme/README.md)，通用控件及呈现契约见[elements](packages/sxxw_elements/README.md)。示例内容与操作见[画廊说明](examples/catalog/README.md)。跨端生成数据由仓库 token 工具维护，不手改 `lib/src/generated/token_data.dart`。

通用控件画廊运行 `flutter run --target lib/elements_main.dart`（在示例目录），提供组件目录、宽屏侧栏/窄屏目录、20 个专页和实际状态交互；原 theme 入口仍可独立运行。

画廊在宿主层注入随 App 打包的 OFL 中文字体，SDK 的平台字体默认策略保持不变。iOS 原生引擎集成测试和独立 XCUITest 的运行方法见[原生验收](examples/catalog/README.md#ios-原生验收)，覆盖中文画面、主题切换以及系统键盘输入保留。

可选 [sxxw_elements_glass](packages/sxxw_elements_glass/README.md) 承载本次指定的 ALiquidGlassTabBar 主底栏场景；core sxxw_elements 继续只依赖 theme。扩展使用公开 liquid_glass_widgets1.17.2（MIT），其 iOS plugin 最低15.0，catalog 原本就是15.0，无需提升项目目标。两个普通示例入口在 runApp 前等待玻璃初始化。Flutter当前包级61/6/8项测试通过，core/glass/catalog三处分析无问题；普通与navigation测试App已通过iOS arm64模拟器构建（串行jobs1），iOS26.2新导航/玻璃5组原生定向通过。首个已提交场景的保持截图不外推启动屏/vsync或持续性能，历史系统掩码中文输入失败边界保持。
