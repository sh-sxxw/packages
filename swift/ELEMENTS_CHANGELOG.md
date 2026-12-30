# Swift elements changelog

## 0.0.14

- 业务列表和分组单选列表在分组没有行时收起标题和说明的高度。列表开头、末尾和连续的空分组都不再增加可见留白。`page.sections` 和 UIKit 的分组下标保持一致，重新添加行后恢复正常布局。

## 0.0.13

- 修复业务列表和分组单选列表中空字符串占用标题或说明高度的问题。对应的 UIKit 数据源回调返回 `nil`，与省略该项时的间距一致。`page.sections` 保留宿主传入的原值。

## 0.0.12

- 修复 0.0.11 中 `SXXWTableViewController` 的 `titleForHeaderInSection` 和 `titleForFooterInSection` 返回空值的问题。非空分组返回当前标题和说明，空分组继续返回 `nil`。数据源和自适应高度的分组视图共用同一份文案。

## 0.0.11

- 新增 [`SXXWGroupedChoice` 和 `SXXWGroupedChoiceView`](ELEMENTS.md#分组单选列表)，复用现有业务列表的行样式、主题和辅助功能。宿主持有选中项与展开的分组。点按已勾选的选项仍会发送一次选择请求。
- 业务列表按主题字体和实际行数测量分组标题与说明，避免放大字号后多行文字与相邻选项重叠。

## 0.0.10

- 新增 [`SXXWTimeRangeSlider` 和 `SXXWTimeRangeSliderView`](ELEMENTS.md#双端时间滑块)。UIKit 与 SwiftUI 共用受控选区、拖动和 VoiceOver 步进。支持自定义分组宽度、末尾不足一个间隔的柱子及点击回调。

## 0.0.9

- [原生 Sheet](ELEMENTS.md#原生-sheet-背景) 的 Liquid Glass 使用 50% 不透明度的系统底色。半屏和展开状态沿用相同设置。

## 0.0.8

- [原生 Sheet](ELEMENTS.md#原生-sheet-背景) 的 Liquid Glass 随深浅色切换系统底色，降低背景透出程度。其他浮层、旧系统毛玻璃和辅助功能的实色回退保持原样。

## 0.0.7

- UIKit 新增 [`SXXWSystemElements.applySheetBackground(to:)`](ELEMENTS.md#原生-sheet-背景)。从 iOS 15 起可为原生 `.pageSheet` 设置单层背景。iOS 26 起使用 Liquid Glass，旧系统使用 `.systemMaterial` 毛玻璃，并遵循系统“降低透明度”设置。

## 0.0.6

- 新增 `SXXWTableViewController`、`SXXWTableView` 和共用的分组、行与动作模型。支持动态行高、开关、只读信息、外链、首次定位、暗色与局部主题。宿主处理选择和更新数据，换肤及程序更新不触发用户事件。见[接入说明](ELEMENTS.md#uikit-与-swiftui-业务列表)与[可操作示例](Examples/ElementsCatalog/README.md#业务列表)。

## 0.0.5

- UIKit 和 SwiftUI 主题控件支持省略 `theme:`。显式实例优先，移除覆盖后恢复继承。系统卡片和开关保留未挂载时的系统样式。已接入的原生底栏托管页面同步主题环境。

- 月历从宿主主题获取日期颜色和字体，SwiftUI 支持继承 `SXXWThemeScope`。保留局部颜色覆盖和选中状态，修复同一容器内多个主题受父视图颜色影响的问题。
- `SXXWSystemElements` 新增 `card(content:theme:)` 和 `toggle(theme:)`，让卡片和原生开关复用 App 主题。

- 新增 `SXXWMonthGrid` 和 `SXXWMonthGridView`。宿主可配置周首、每日标记、禁用日期、相邻月份与选中六边形的文字颜色，并控制选中和翻月结果。两种接入共用六行布局、选中动效、滑动翻页与辅助功能操作。
- 新增 `SXXWGlassSurface` 与 `SXXWSystemElements.glassButton(prominent:)`。加载胶囊复用浮动材质，开启“降低透明度”时自动切换为不透明背景。
- 新增 `SXXWSystemElements` 卡片样式与空态标签，以及支持多行测量和胶囊样式的 `SXXWPaddedLabel`。
- 新增 `SXXWColorSwatch` 和 `SXXWLoadingPill`。色块随主题刷新边框，加载胶囊支持延迟显示、取消、文案更新和减少动态效果。
- 独立玻璃栏拖动释放以抬手触点计算目标，避免跨过标签边界时误选相邻项。

## 0.0.4

- SwiftUI 独立玻璃栏会先让胶囊滑动、选中图标渐变，再更新页面选择。交付前连续点击只提交最新目标。UIKit 宿主可通过 `presentSelection(_:onFirstFrame:)` 接入同一交付时机。

## 0.0.3

- 独立玻璃栏的标准高为 88pt，底部留白 4pt，Clear Liquid Glass 底板 tint 的 alpha 为 0.28。
- 普通点击在抬手并提交选中后开始滑动，拖动时即时预览。新增可选的 `selectedIcon`，和指示器共用动画采样及每帧绘制。

## 0.0.2

- UIKit 和 SwiftUI 的独立玻璃栏默认在 iOS 26 起使用 Clear Liquid Glass 底板与轻量选中指示器。保留系统增强对比度、降低透明度和旧版系统的材质适配。
- 玻璃栏顶部留白 20pt，底部留白 10pt，默认总高 94pt。新增 `bottomPadding` 供宿主对齐自绘内容，实际高度随 Dynamic Type 变化。

## 0.0.1

- 新增 UIKit 和 SwiftUI 共用的原生导航栏标题样式，沿用系统背景与玻璃，保留宿主的导航栈和工具栏操作。
- 新增基于系统 `UITabBarController` 的 `SXXWMainTabBarController` 和 `SXXWMainTabView`，以稳定 ID 承载独立页面。UIKit 和 SwiftUI 目录的主底栏切换到系统样式，旧版独立玻璃栏作为兼容入口保留。
- 拒绝把祖先控制器设置为标签页。更新栏目标题、图标或无障碍标识时保留原生标签项的角标与启用状态。
- 按 Swift/鸿蒙共同基线对齐 P1 选择图形、Slider 装饰、日期触发器/面板、普通 Popup 阴影；选择图形使用可溢出绘制区域保留焦点环及弹跳。日期按视觉按钮表面计算面板间距。
- 两种宿主统一 P1 初值、状态开关、分卡和反馈位置，增加普通/快速反向/中途减弱动画入口并取消卸载后的延迟动作；数字输入增加可选 actionImage 样式，继续复用同一 action 和编辑器。
- 修复可选图标动作被尾部布局拉宽与SF Symbol alignment insets导致的图形过小；图标分支保持44触控宽和16图形，文字回退恢复原布局priority；日期共用calendar图形也按14实际尺寸显示。
- 本轮未改 Slider 抬手、数字分隔符选区及连续退格行为；这几项由后续协调修复单独验收。本轮构建与原生对齐证据另记，历史通过数量不作为新源码验收。
- 增加 P1 单选、三态、单值 Slider、数字串格式化/输入对、纯日期/区间、锚定 Popup/Tooltip、确定进度与独立 Count/Dot Badge；每项提供 UIKit 与 SwiftUI 同对象封装及两个宿主示例。
- 补齐手绘 Slider/Progress/CountBadge 的 UIKit自然尺寸测量，保护SwiftUI实际绘制区域及输入对宽度提议下的自然高度。
- 日期复用同一日历主体并明确 draft/确认/取消；Slider 处理小数网格、拒绝回读、键盘相邻值及生命周期静默清理；输入保留原生编辑对象、选区与组合文本。
- 修复分组符边界退格、输入对绑定回读、Slider 的极短尾段与密集格点步进，以及单日草稿的重复通知。
- 增加 P1 纯模型、控件、SwiftUI Apphost 与原生例子交互的定向验证；精确结果按本轮文档记录。


- 增加 P0 通用控件的 UIKit 单一实现，复用既有 theme、字体解析与设计 token。
- 增加 SwiftUI 的同对象封装、受控 Binding、环境映射、输入保护和 UIKit 呈现结果适配。
- 增加独立 ElementsCatalog，UIKit 与 SwiftUI 宿主共用控件，目录/分组预览/状态调节参考 a_elements example。
- 增加用户事件、输入/显隐、配置覆盖、骨架保留、呈现一次性、桥接生命周期和原生示例测试。
- 迁移P0控件各自的参考动效、共享shimmer及内容过渡；三种modal区分时序，支持快速重定向和减少动态效果，SwiftUI复用UIKit。
- 补齐 TabBar 标签/图标与整项下划线动画、滚动揭示和分隔线；新增用户指定的玻璃主底栏及同一 UIKit 的 SwiftUI 封装、受控拒绝回弹与材质回退。
- 菜单改用库自身 UIKit 锚定面板，保留分阶段动效并修复原生触控、重复触发和退出结果所有权。
- 对齐 Input 双侧留白/clear 聚焦条件、IconButton 主前景、Segmented outline/hover 和 Card 默认无边框；样式继续消费已有 token。
- P1 仅通用控件；没有增加交易或 route 产品；没有打包 SDK 字体或改变 theme 默认行为。
