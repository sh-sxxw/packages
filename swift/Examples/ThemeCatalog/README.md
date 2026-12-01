# Swift ThemeCatalog

同一示例包含 UIKit 直接接入与 SwiftUI 封装页面，二者复用一个 UIKit 主题实例和预览 controller。使用系统控件展示 system/light/dark、基础颜色、排版与输入保留；不依赖 elements 或 route。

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

如需修改工程生成配置，在本目录使用 `xcodegen generate --spec project.yml`。SDK API、存储与 scene 外观接入见 [Swift README](../../README.md)；实际测试和中文字体环境限制见 [验证记录](../../../docs/theme-validation.md)。
