# 变更记录

## 0.0.14

- 修复 Swift Elements [业务列表](swift/ELEMENTS.md#uikit-与-swiftui-业务列表)和分组单选列表中没有行的分组额外占用间距的问题，保留原分组下标。

## 0.0.13

- 修复 Swift Elements [业务列表](swift/ELEMENTS.md#uikit-与-swiftui-业务列表)的分组标题或说明传入空字符串时出现额外留白的问题。

## 0.0.12

- Swift Elements [业务列表](swift/ELEMENTS.md#uikit-与-swiftui-业务列表)恢复了通过 UIKit 数据源读取分组标题和说明的能力。分组文案仍按主题字号换行，只显示一次。

## 0.0.11

- Swift Elements 新增[分组单选列表](swift/ELEMENTS.md#分组单选列表)。UIKit 与 SwiftUI 支持跨组单选、展开更多选项和禁用单项。收起分组后保留宿主的选择。

## 0.0.10

- Swift Elements 新增[双端时间滑块](swift/ELEMENTS.md#双端时间滑块)。可拖动两端、平移选区、按秒或分钟调整，并在时间轴上展示和点选分布柱。

## 0.0.9

- iOS 26 及以上的[上滑面板](swift/ELEMENTS.md#原生-sheet-背景)将玻璃底色的不透明度从 32% 提高到 50%。

## 0.0.8

- 调低 iOS 26 及以上 [上滑面板](swift/ELEMENTS.md#原生-sheet-背景) 的玻璃透明度，减少底图对文字的干扰。旧系统的毛玻璃保持原样。

## 0.0.7

- Swift Elements 新增 [UIKit 原生 Sheet 背景](swift/ELEMENTS.md#原生-sheet-背景)。整个面板在 iOS 26 起使用 Liquid Glass，旧系统使用毛玻璃。

## 0.0.6

- Swift Elements 新增[统一业务列表](swift/ELEMENTS.md#uikit-与-swiftui-业务列表)。UIKit 和 SwiftUI 共用表格控制器，支持分组选项、开关、勾选、外链、空态和首次定位。颜色、排版和行尺寸继承 App 主题。

## 0.0.5

### Swift 主题继承

- UIKit 支持在窗口或视图上设置 `sxxwTheme`。`SXXWThemeViewController()` 和依赖主题的 Elements 可省略 `theme:`，默认跟随最近作用域。显式指定仍优先，调用 `inheritTheme()` 恢复继承。
- SwiftUI 包装默认读取最近的 `SXXWThemeScope`。宿主为独立创建的 `UIHostingController` 根视图注入同一实例。
- 更新[App 主题接入指南](docs/app-theme.md#swift-主题继承)、[开发规范](SKILLS_SPEC.md)和项目技能。原生视图和静态样式由宿主刷新。使用旧版的 App 需要先核对其锁定版本支持的接口。

### Swift 控件与系统样式

- 新增支持滑动翻月和日期标记的月历、分组列表与卡片样式、色块、加载胶囊和自适应玻璃材质。
- 修复独立玻璃栏在标签边界拖动松手时可能选错相邻项的问题。

更多记录见 [Swift Theme](swift/CHANGELOG.md) 和 [Swift Elements](swift/ELEMENTS_CHANGELOG.md)。
