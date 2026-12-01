# Flutter theme

当前实现 `packages/sxxw_theme`，示例位于 `examples/catalog`。elements 和 route 未创建。运行时只依赖 Flutter SDK，不包含私有 hosted 源、字体下载或业务包。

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

包 API、作用域和存储契约见[包说明](packages/sxxw_theme/README.md)，示例内容与操作见[画廊说明](examples/catalog/README.md)。跨端生成数据由仓库 token 工具维护，不手改 `lib/src/generated/token_data.dart`。

画廊在宿主层注入随 App 打包的 OFL 中文字体，SDK 的平台字体默认策略保持不变。iOS 原生引擎集成测试和独立 XCUITest 的运行方法见[原生验收](examples/catalog/README.md#ios-原生验收)，覆盖中文画面、主题切换以及系统键盘输入保留。
