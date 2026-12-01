# SXXW Theme 画廊

仅使用 Flutter 原生 Material 控件消费 sxxw_theme，不实现 elements 或 route。提供原生控件、66 基础色、设计基础、112 组件角色四页；顶部选择 system/light/dark，调色板按钮切换固定宿主品牌覆盖，恢复按钮回到初始黑色模式。输入内容由宿主持有，切换主题时保留。原生对话框/底部面板用于检查主题继承。

从仓库根进入示例目录后运行：

```sh
cd flutter/examples/catalog
flutter pub get
flutter run
flutter analyze
flutter test
flutter build web
```

项目包含 Android、iOS、Web 工程。iOS 实机签名由宿主自行配置，仓库不写个人 development team。示例不使用持久化，仅当前进程保留主题偏好；刷新/重启回到初始状态。组件角色色块展示数据，不表示对应组件已经交付。

`sxxw_theme` 通过仓库内相对 path 依赖接入，无需克隆参考库或修改本机包路径。

示例声明 Material Icons 和 Flutter 模板中的 Cupertino Icons 字体。中文由示例宿主通过 `SxxwThemeController.fontFamily` 注入 `CatalogNotoSansSC`，避免原生运行环境缺失系统中文回退字体时显示方框。资源采用与 Swift example 相同的 [Google Fonts Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 完整可变字体，约 17.8 MB，随 App 附带 [OFL 1.1 许可](assets/fonts/OFL.txt)，运行时不下载。SDK 包继续默认使用平台字体，不携带此资源；示例没有引入参考库字体或品牌资源。

## iOS 原生验收

使用专用、已启动的模拟器，并在每条命令中指定 UUID。以下命令在本示例目录执行；替换 `CATALOG_SIMULATOR_ID`，不要使用 `booted` 代替设备 ID。

```sh
export CATALOG_SIMULATOR_ID='<SIMULATOR_UUID>'
flutter pub get
xcrun simctl ui "$CATALOG_SIMULATOR_ID" appearance dark
SXXW_THEME_ARTIFACT_DIR=/tmp/sxxw-flutter-integration \
  flutter drive --target integration_test/theme_native_test.dart \
  --driver test_driver/native_theme_driver.dart \
  -d "$CATALOG_SIMULATOR_ID" --no-pub --timeout 240
```

该测试在 iOS Flutter 引擎运行，检查亮色、黑色、系统模式解析出的实际背景 token、同一 controller 的中文内容、选区和焦点，并保存原生截图与 `native-report.json`。测试另对中文段落的真实渲染像素比较普通/中等字重与显式 `wght=400/500`，防止可变字体落到默认 Thin 轴。这里的文本由 `WidgetTester` 注入编辑值；系统键盘通道由下面的独立测试覆盖。持续进度动画使用有界等待，不依赖 `pumpAndSettle`。

独立 XCUITest 需要 Xcode 与已安装的 XcodeGen。先构建并安装普通入口的 App，再选择一个新的产物目录运行：

```sh
flutter build ios --simulator --debug --no-codesign --no-pub --target lib/main.dart
xcrun simctl install "$CATALOG_SIMULATOR_ID" build/ios/iphonesimulator/Runner.app
python3 native_test/run_ios_input.py \
  --device "$CATALOG_SIMULATOR_ID" \
  --artifacts /tmp/sxxw-flutter-native-input
```

该测试通过 iOS `XCUITest.typeText` 输入 `中文主题保留123`，切换亮色、黑色和系统模式后检查文本与原生键盘保留，并采样原生截图背景像素。随后宿主脚本把模拟器系统外观从黑色改为亮色，检查系统模式跟随且输入保留。结果写入 `summary.json`、`xcodebuild.log` 和 `NativeInput.xcresult`，截图附件可用以下命令导出：

```sh
xcrun xcresulttool export attachments \
  --path /tmp/sxxw-flutter-native-input/NativeInput.xcresult \
  --output-path /tmp/sxxw-flutter-native-input/attachments
```

`typeText` 覆盖系统输入通道，不代表真人拼音候选组合、所有输入法或实机已经验收。宿主也可给集成测试设置 `SXXW_THEME_OCR_TOOL`，工具协议为 `<tool> <screenshot.png> <output.json>`，JSON 中 `observations[].text` 用于核对最终截图可见的中文输入；不设置时仍保留截图供视觉检查。

实际执行结果由本次交付记录报告；Web 构建或浏览器截图不证明移动设备、输入法和读屏路径已通过。
