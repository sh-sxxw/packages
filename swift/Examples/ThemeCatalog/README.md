# Swift ThemeCatalog

同一示例包含 UIKit 直接接入与 SwiftUI 封装页面，二者复用一个 UIKit 主题实例和预览 controller。使用系统控件展示 system/light/dark、基础颜色、排版与输入保留；不依赖 elements 或 route。

## 从窗口继承主题

[场景入口](Sources/AppDelegate.swift)为每个窗口设置 `window.sxxwTheme = theme`，使用当前场景的存储恢复偏好，并同步窗口的系统外观。[预览页](Sources/ThemeSampleController.swift)使用 `ThemeSampleController()` 创建，挂载后在 `applyTheme` 中更新系统控件。切换模式时继续使用当前窗口的主题控制器。

进入 SwiftUI 页时，新建的 `UIHostingController` 通过 `SXXWThemeScope(theme: theme)` 传递同一实例。`SXXWThemedController` 从环境解析主题，再交给 UIKit 工厂。可以在任一页切换明暗，返回时检查输入内容和选中状态。

## 打开与运行

在仓库根打开 `swift/Examples/ThemeCatalog/ThemeCatalog.xcodeproj`，选择 `ThemeCatalog` scheme 和 iOS 模拟器后运行。工程通过相对路径引用仓库根的 Package.swift，不依赖其他本地项目。已经提交 Xcode 工程和 Info.plist，无需安装 XcodeGen。

示例应用下限为 iOS 15，SDK 产品下限仍为 iOS 13。命令行构建，在仓库根执行，并替换设备 ID：

```sh
xcodebuild -project swift/Examples/ThemeCatalog/ThemeCatalog.xcodeproj \
  -scheme ThemeCatalog \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-theme-sdk-build \
  CODE_SIGNING_ALLOWED=NO build
```

## UI 测试

```sh
xcodebuild -project swift/Examples/ThemeCatalog/ThemeCatalog.xcodeproj \
  -scheme ThemeCatalog \
  -destination 'platform=iOS Simulator,id=<DEVICE_ID>' \
  -derivedDataPath /tmp/sxxw-theme-sdk-build \
  -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test
```

如需修改工程生成配置，在本目录使用 `xcodegen generate --spec project.yml`。SDK API、存储与 scene 外观接入见 [Swift README](../../README.md)；实际测试、字体诊断与显示结果见 [验证记录](../../../docs/theme-validation.md)。

## 中文显示与字体

示例启动时通过 CoreText 检查系统回退字体能否映射界面中文。系统支持时继续使用系统字体；缺字时由示例宿主通过 `SXXWThemeConfiguration.fontFamily` 注入内置 Noto Sans SC。导航标题、原生返回、分段按钮、正文、输入提示和恢复按钮都消费同一 UIKit `resolved.font`，SwiftUI 页面复用该实现。

资源来自 [Google Fonts 的 Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc)，完整可变字体约 17.8 MB，随 App 附带 [OFL 1.1 许可](Resources/Fonts/OFL.txt)。字体只加入示例 App；SPM SDK 产品继续默认使用系统字体，不携带此资源，运行时不联网下载。

字体原始 PostScript 名包含 `Thin`，实际字重由 UIKit 解析其 `wght` 轴：正文 400、标题 500，显式 650 按共同规则取最近百档 700；最终值限制在字体支持范围。字体字重和 Dynamic Type 仍由 SDK 处理，示例不另行解析。读取旧偏好时保留模式和覆盖，并重申当前宿主字体策略；reset 同样保留正常中文显示。

`CatalogTypographyTests` 验证中文字形、实际字体轴、文字缩放和旧偏好恢复；UI 测试继续检查切换、输入保留和 SwiftUI 封装。字形检查与实际运行截图分别验收，辅助功能文案存在不能证明画面已经显示汉字。
