# theme 需求

本文保留已实现 theme 的需求与设计基线，专项检查已结束。本轮 elements P0 复用现有 token、UIKit 解析与 SwiftUI 封装、Flutter 包和 HarmonyOS HAR，不开启新的主题功能。当前 API 与实际构建/行为结果分别见 [实现与接入](theme-implementation.md) 和 [验证记录](theme-validation.md)，不能把源码存在视作全部设备验收通过。总范围见 [需求](requirements.md)，模块依赖见 [架构](architecture.md)，工具链约束见 [兼容性](compatibility.md)，检查方式见 [验收](acceptance.md)，参考版本与差异见 [参考审计](reference-audit.md)。

## 状态与首期边界

| 状态 | 内容 |
| --- | --- |
| 已确认 | 统一组件库分别提供 Swift、Flutter、HarmonyOS 的 theme、elements、route；theme 与 elements 参考 `broker_app/a_packages/` 的组件实现和样式。 |
| 已确认 | Swift 同时支持 UIKit 与 SwiftUI，统一由 UIKit 实现，SwiftUI 通过封装复用，减少重复维护；elements 首期只做通用控件，交易组件后续考虑。 |
| 已确认 | theme 三端共用同一份设计 token 并对齐参考标准，专项检查已结束；当前仅由 elements P0 消费，route 暂不实现。 |
| 建议基线 | 三端共享设计 token 的名称、值和行为语义，各端采用本平台类型与注入方式；Swift 的主题分层和桥接细节按下文建议组织。下文未另标记的契约均属于建议基线，不表示用户已逐项确认。 |
| 建议基线 | 首期提供主题消费、切换和宿主覆盖；示例展示 token、主题切换和控件状态，不纳入运行时设计编辑器。 |
| 后续 | 设计编辑器、可视化调色台、滑块编辑、草稿管理及其持久化不纳入首期；有独立需求后再评估，不因参考库存在这些界面自动实现。 |
| 已采用 | 66 基础色、112 组件角色、27 通用语义色、133 标量；显式品牌覆盖、各端 schema v1 存储和包名称，详见当前接入文档。 |
| 待定 | 发布与许可、最低版本实际运行覆盖、跨端持久化互读及高级主题动画等后续承诺。 |

theme 定义展示规则和主题设置，不承载业务数据、认证、网络、路由和页面生命周期。依赖方向为 `elements → theme`；route 独立，宿主负责组合。参考库中的交易颜色、业务扩展、私有发布配置和历史兼容接口不自动进入本库。

当前采用的颜色/标量清单、显式品牌覆盖、声明版本和各端存储格式以 [theme 接入](theme-implementation.md) 为准；其他尚未实现的候选能力仍不自动纳入。

## 参考快照与采用原则

本次实际核实的是本地 `/Users/dbb/Apex/broker/a_packages/a_theme`，参考仓 HEAD 为 `3c256f1dc2d470e3b9d7fe788f2d295528708e25`。该包的 `docs/defaults.md` 记录其默认黑白主题来源为 Chain-Web UI Kit `6958aa40`，涉及 `theme-black.scss`、`theme-light.scss`、`index.scss`、`breakpoints.scss` 和 UI Kit 页面；这里记录的是参考包的来源声明，不代表本次重新审计了上游 Web 仓库。

建议以参考快照的**当前标准配方**作为默认展示基线，而非将整个参考库搬入本仓。当前实现中的标准值与历史兼容值应分开记录：

- `lib/src/colors.dart` 当前包含 66 项基础颜色，保留 CSS token 名、black/light 值和透明度；部分历史文档仍写 64 项。
- `lib/src/component_colors.dart` 当前包含 112 项组件专用角色。本轮完整保留这些主题数据，角色存在不表示对应 elements 已实现。
- 参考库含八组 31 字段的语义调色板，其中 `trade` 属于业务语义。本库不据此添加交易组件，也不以品牌色推断业务方向；若未来需要，应由宿主或独立扩展提供。
- 来源文档和实现有差异时逐项登记，不能把陈旧累计数或描述当作最终 token 清单。来源与许可处理见 [参考审计](reference-audit.md)。

参考包许可证标注为 `Proprietary. All rights reserved.`。本轮按要求提取设计数值并独立实现主题，不复制其控制器、组件源码、字体或品牌资产；本库发布许可及后续代码复用条件仍待定，不据参考行为创建开源许可证。

## 建议的标准 token

### 颜色

基础色、语义色和组件状态角色分层维护。基础色保留准确的色彩空间、alpha 和黑/亮配对；语义色表达表面、内容、边框、品牌和通用反馈用途；组件角色只表达基础语义无法直接表达的具体部位与状态。业务页面消费语义或组件角色，不复制 HEX。

以下是参考快照的代表值；完整采用清单在 [统一 token](../design/tokens/theme.json)，本表不代替完整快照。

| 参考 token | 黑色系 | 亮色系 |
| --- | --- | --- |
| `--Background-Page` | `#08080b` | `#f4f5f8` |
| `--Background-Widget` | `#0a0a0e` | `#ffffff` |
| `--Background-Input` | `#272727` | `#f9fafb` |
| `--Background-Float` | `#1e1e22` | `#ffffff` |
| `--Background-Card` | `#17171a` | `#ffffff` |
| `--Content-Primary` | `#ececf3` | `#16181e` |
| `--Content-Secondary` | `#a3a3aa` | `#7a808c` |
| `--Content-Disabled` | `#6f6f78` | `#6f7b89` |
| `--Border-Primary` | `#212125` | `#dee2e8` |
| `--Brand-Default` | `#0a7cff` | `#0a7cff` |
| `--Brand-Default-Opacity` | `rgba(10,124,255,0.14)` | `rgba(10,124,255,0.18)` |
| `--Overlay-Hover` | `rgba(255,255,255,0.06)` | `rgba(0,0,0,0.03)` |

`--Content-Disabled` 的亮色值以参考实现为上述值；其 `docs/defaults.md` 中“亮色继承暗色”的说明已与实现不一致，不能直接沿用。半透明填充应在实际表面上合成后检查前景可读性，不能只比较原始 HEX。

品牌覆盖采用显式 token 覆盖，不运行平台 seed 算法；主色变化重算两项派生透明色，显式派生覆盖优先，其余颜色保持标准值或宿主显式值。标准色、宿主品牌覆盖和组件显式覆盖分别可追踪。

### 排版

| 项目 | 建议标准值与边界 |
| --- | --- |
| 标准字号 | `12 / 14 / 16 / 18 / 20 / 24 / 28 / 32 / 40`，共九档。 |
| 字重 | 正文和标签 400；标题及强调数值 500。具体组件可以声明必要的语义例外。 |
| 行高 | tight `1.0`、relaxed `1.5`；与字号独立，多行长提示显式选 relaxed，不根据本次是否换行临时切换。 |
| 字体 | 默认使用平台字体回退；宿主可注入字体资产。首期不下载或内置参考 Web 字体。 |
| 旧档位 | 参考库的 `10 / 36` 是历史兼容成员，不自动成为本库标准或兼容承诺。 |

参考 Flutter 标准配方映射为：display `40/32/32`，headline `32/28/24`，title `20/16/14`，body `16/14/12`，label `14/12/12`（均按大/中/小排列）。三端采用相同角色数据和 lowerCamelCase ID；不能将普通旧配方的 `40/36/32`、label 最小 `10` 误记为当前标准配方。

排版 token 表达字号、字重、用途和目标行高，不要求三端字体字形、基线或控件内在尺寸逐像素相同。需分别验证实际字体度量、截断、换行、对齐及系统文字放大。宿主提供自定义字体时，回退和语言覆盖由接入说明交代。

### 间距与圆角

| 项目 | 建议标准值 |
| --- | --- |
| 固定间距 | `2 / 4 / 6 / 8 / 10 / 12 / 14 / 16 / 18 / 20 / 24 / 32 / 40 / 48 / 64`，共十五档。 |
| 默认语义间距 | base `16`；pageHorizontal/pageVertical `24`；sectionGap `32`；itemGap `8`。 |
| 规范圆角 | `4 / 6 / 8 / 10 / 12 / 16 / 20 / 24`，另有 full 和 circle。参考 full 数值 `999`，circle 为尺寸的 `50%`。 |
| 默认组件圆角 | button `8`、input `4`、card `8`、badge full、menu `4`、dialog/sheet `16`、checkbox `2`、iconButton `8`；sheet 仅顶部。 |

固定间距按目标档位直接选用，不通过 base 倍率推导。宿主显式语义覆盖可接受有限、非负数值，不强制量化或吸附；参考库旧间距 `56` 不自动纳入标准。

组件圆角是组件部位配置，不要求所有控件使用同一个全局半径。上述参考默认值中 checkbox `2` 是组件特定值；input 也可能有黑/亮视觉变体。full 以最终形状表达胶囊，circle 按实际尺寸计算，不能将 `0.5` 当绝对圆角。圆形滑块等不因共享圆角设置变为圆角矩形。

### 断点、层级与动效

| 项目 | 参考标准值与建议含义 |
| --- | --- |
| UI Kit 断点 | mobile `768`、tablet `1024`、desktop `1280`，均含上限，即 `width <= limit`；再大为 wide。只提供分类，不替宿主决定页面布局。 |
| 层级 | base `0`、widgetActive `10`、dropdown `100`、sticky `200`、drawer `300`、overlay `400`、modal `500`、popover `600`、toast `700`、max `9999`。这是语义顺序，不是各平台全局可比较的实际 z 值。 |
| 时长 | quick `120ms`、base `160ms`、emphasis `220ms`、number `300ms`、stagger `80ms`。 |
| 曲线 | easeOut `(0.16,1,0.3,1)`；easeIn `(0.4,0,1,1)`；easeStandard `(0.4,0,0.2,1)`；easeSpring `(0.34,1.56,0.64,1)`。 |

参考设计编辑 controller 另有 compact `600` / expanded `840` 且采用 `< limit` 的分类。这与 UI Kit 三档断点不是同一契约，不作为第二套默认值一并引入。本轮采用上表三档分类，并允许宿主显式覆盖阈值，合并后必须严格递增。

动效须响应平台减少动态效果设置；原生导航转场不受上述组件动效参数强制替换。实际弹层顺序仍由所在window、scene、overlay或容器管理，不能承诺一个全局数字可以跨这些边界排序。

## 主题设置、作用域与注入

建议支持 `system / light / dark`，将用户模式偏好与当前系统实际外观分开。system 模式应随所属作用域的系统环境更新，不能保存一次系统亮度后永久当作当前模式。

主题配方采用稳定 ID；显示名称可本地化，不能作为存储键。配方和配置快照不可变，未知 ID 的回退目标明确；自定义颜色需要校验色彩空间、数值与透明度。当前仅提供 standard 黑/亮配方和显式覆盖，不提供用户 seed 算法或其他内置配方。

宿主创建、注入并释放主题实例；不设进程唯一的 currentTheme，不在包内查找全局当前窗口。建议支持根主题和局部覆盖：

- 不同 App 实例、窗口、scene 或界面子树可使用不同主题；一个作用域的覆盖和重置不能改动另一个作用域。
- 同一作用域混用 UIKit 与 SwiftUI 时，两者必须使用同一 ThemeUIKit 主题实例及配置来源；SwiftUI 封装不复制配方、主题设置或维护第二个解析器。不同作用域仍可注入不同实例。
- 弹层、菜单和模态内容继承其所属主题作用域；跨容器展示由宿主明确传递，不能隐式取全局主题。
- 组件从当前注入环境读取颜色和样式，不长期缓存首次读取的主题；更新已显示内容、复用单元和浮层时保留用户值、焦点、选区、滚动及 loading 状态。

建议覆盖优先顺序为：组件公开的显式配置 → 最近作用域的组件/语义覆盖 → 宿主配方或已配置的原生组件样式 → 标准默认值。每个控件须说明其具体回退，不能让库的默认值覆盖宿主已明确提供的边框、字体或内边距。未提供某个可选角色时仍可使用通用控件；缺失必需配置时给出可定位的错误。

清除单项覆盖应恢复继承，而不是写入当时解析出的默认值；清空颜色覆盖不重置字号，重置一个作用域不重置其他作用域。是否对明暗分别保存各类覆盖须在公开 API 确定前记录。颜色、数值和可插值配置的动画覆盖全部字段；无法连续插值的“继承/显式”切换需有确定规则，不以返回固定对象冒充插值。

## Swift 统一实现与封装

用户已确认的实现策略是 UIKit 统一实现、SwiftUI 封装复用。以下 ThemeCore、ThemeUIKit、ThemeSwiftUI 是已创建的 `SXXWThemeCore`、`SXXWThemeUIKit`、`SXXWThemeSwiftUI` 简称，当前公开 API 见 [Swift 接入](../swift/README.md)。

| 层 | 建议职责与依赖 |
| --- | --- |
| ThemeCore | 平台无关的 token、配方数据、偏好和配置快照；不导入 UIKit/SwiftUI，不保存视图、窗口、环境对象或平台颜色/字体类型 |
| ThemeUIKit | 依赖 ThemeCore，统一负责主题解析、覆盖优先级、平台颜色/字体配置、所属 trait 环境和 Dynamic Type 适配，向控件提供当前已解析配置 |
| ThemeSwiftUI | 依赖 ThemeUIKit，仅提供 Environment 注入、已解析 UIKit 类型到 SwiftUI 消费类型的转换、观察及桥接生命周期；不另建配方、组件样式或独立主题状态源 |

SwiftUI 封装和 UIKit 控件读取同一个作用域实例。SwiftUI 调用方的主题修改意图进入 ThemeUIKit，已解析配置再供两种调用方式观察；Environment 中的读取结果不反向生成新的设置并循环回写。SwiftUI body 重算、representable 更新或页面重新显示不能自动重建主题实例或恢复默认配方。

跨 UIKit/SwiftUI 边界时，主题实例和必要的宿主自定义 Environment 依赖必须显式传递，并在宿主依赖变化后同步更新。不能假定 UIHostingController 或 representable 自动继承任意自定义环境值。桥接点需声明它接受的环境字段和覆盖优先级，不复制整个未知环境，也不隐式查找全局对象。

系统外观、语言、文字大小及无障碍环境要按当前作用域协调传入，具体 trait 传播与观察方式在最低系统确定后选用。字体由统一解析层处理缩放，SwiftUI 类型转换不能再次缩放；局部显式外观也不能在两层各自独立覆盖一次。UIKit 持有的交互状态和 SwiftUI 侧的输入绑定在主题更新时保留。

宿主拥有主题实例；封装只释放其自己建立的观察、订阅和桥接引用，不因一个 SwiftUI 视图拆卸而销毁其他控件仍在使用的共享实例。具体的观察框架、Coordinator 设计及更新版本标识待实现时决定，不据技能示例升级系统要求。

## 三端适配与单位

| 平台 | 建议职责 |
| --- | --- |
| Swift ThemeCore | 保存平台无关的设计值、配方与设置数据；不依赖 UI 框架。 |
| Swift ThemeUIKit | 统一解析与配置，映射 UIColor/UIFont 等类型，处理当前 view/trait 环境、Dynamic Type 和已显示控件刷新；不以进程全局屏幕或 UIAppearance 代替作用域。 |
| Swift ThemeSwiftUI | 依赖 ThemeUIKit，桥接 Environment、消费类型、观察和生命周期；与 UIKit 同实例同源，不维护第二套样式、配方或解析流程。 |
| Flutter | 使用 ThemeData/ColorScheme/ThemeExtension 等平台机制，将 light/dark/mode 绑定到宿主；保留系统 TextScaler 和宿主组件主题。具体状态管理框架由宿主选择。 |
| HarmonyOS | 使用目标 SDK 支持的 ArkUI 主题/状态和组件类型，在相应 UIContext、窗口或组件作用域中解析并更新；具体 API 先核对 SDK 声明与兼容性，不从技能示例推定。 |

token 的设计数字与渲染单位应分开：Flutter 使用逻辑像素，Swift 布局使用 point，HarmonyOS 布局与文字分别考虑 vp/fp。文字单位转换、系统放大策略和实际行高须在三端分别验收，不能直接把同一个裸数转换成物理像素。

参考 `AThemeTokens` 的 controlHeight 为 `48`、controlIconSize 为 `20`。这记录了参考默认值，不等于用户已确认三端统一最小可点击尺寸。视觉高度、布局尺寸和可操作区域应分别说明；原生触控、键盘和无障碍操作遵循目标平台要求，不用 Web 紧凑外观缩小可操作区域。最终尺寸约定见 [兼容性](compatibility.md)。

## 可选持久化与恢复

建议 theme 默认可纯内存使用，持久化通过宿主注入的适配器开启；不硬依赖数据库、缓存库、网络或某个状态管理框架。偏好设置与用户业务数据分开，旧参考库偏好没有自动迁移承诺。

若首期提供持久化接口，须保护以下行为：

1. 设置操作先同步更新当前 UI，再按顺序保存不可变快照；快速切换不能让旧写入最后覆盖新设置。
2. 慢恢复结果不能覆盖恢复调用之后的用户选择；即使用户再次选择相同值，也属于新的用户动作。重复恢复的合并或拒绝策略明确。
3. 损坏数据、未知版本、非法颜色或非法模式保留当前有效状态并向宿主报告；未知配方 ID 按约定回退，不能使App无法启动。
4. 单次读取或保存失败不回滚已生效 UI，也不使后续写入队列永久失败；重试、错误清除和完成时机可观察。
5. reset 恢复本实例明确定义的初始设置；单项恢复与全量reset分开。释放后停止通知，已接受写入是否继续及关闭前等待能力写入API；不能承诺强杀进程前必然落盘。
6. 同一存储键的多实例、多窗口或跨端并发策略由宿主明确，库不暗中创建全局单写入者。

参考快照的设置格式包含 version、presetId、mode、seedArgb；本库使用各端独立 schema v1，保留精确 RGBA，不兼容参考旧偏好，也不承诺跨端互读。设置包括本轮公开的显式覆盖，不包含设计编辑草稿；具体字段见各端接入文档。

## 剩余决策与验收

当前 API、token、品牌规则、声明版本和可选存储已落地；以 [接入](theme-implementation.md) 和 [兼容性](compatibility.md) 为准。三端示例已有对应原生模拟器运行证据；后续需要结合具体宿主收敛发布/许可、最低版本与实机、其他字体/输入法和未覆盖 UI 路径、跨端存储互读或旧数据迁移、高级动画与跨 scene 偏好协调；不因本轮实现自动承诺这些能力。

## 验收要求

下列是总体需求的验收要求；本轮实际执行和未覆盖范围见 [验证记录](theme-validation.md)，不表示每项均已验收，不把构建成功写成视觉或交互通过。

| 范围 | 可观察成功条件 |
| --- | --- |
| token与默认值 | 采用清单的名称、黑/亮值、alpha、字号、字重、间距、圆角、断点边界和动效参数与本次冻结基线一致；兼容项与标准项分开。 |
| 配方与覆盖 | 校验无效输入、稳定ID、未知ID回退、覆盖优先级、逐项恢复、组间隔离及实际插值；宿主显式样式得到保留。 |
| 外观同步 | light/dark/system、系统实时变化、根/局部覆盖、弹层继承、两实例及多scene互不污染；同一作用域 UIKit/SwiftUI 使用同一 ThemeUIKit 实例，环境跨桥接显式透传，更新不循环回写或重复缩放。 |
| 状态保留 | 切换主题不丢输入值、组合输入、光标/选区、焦点、选择、滚动或loading；不产生额外业务事件。 |
| 排版与交互 | 各端实际字体/回退、系统字号放大、小屏/iPad宽度、RTL、长文本、键盘/焦点、VoiceOver或平台读屏、减少动态效果分别验证。 |
| 持久化（若提供） | 慢恢复与新动作竞态、快速写入顺序、损坏数据、失败后重试、实例释放和已排队写入行为符合约定。 |
| 平台接入 | ThemeUIKit 可直接被 UIKit 宿主消费，ThemeSwiftUI 按声明依赖消费同一实现；body 重算与拆卸不重置共享配置，订阅按所有权释放。各端构建和示例运行、布局、交互分别有本次证据；预览不替代原生目标验收。 |

完整测试层级、设备边界和结果记录见 [验收矩阵](acceptance.md)。

## 官方依据与参考入口

- 参考快照的关键文件：`a_theme/SPEC.md`、`docs/defaults.md`、`docs/api.md`、`docs/integration.md`；实现核对 `lib/src/colors.dart`、`typography.dart`、`spacing.dart`、`foundations.dart`、`defaults.dart`、`radii.dart`、`controller.dart`、`settings.dart`、`design_controller.dart` 与 `palette_controller.dart`。来源可访问性与许可不在这里推定，见 [参考审计](reference-audit.md)。
- [SwiftUI EnvironmentValues](https://developer.apple.com/documentation/swiftui/environmentvalues)：环境值与所属视图层级；[UIKit traitCollection](https://developer.apple.com/documentation/uikit/uitraitenvironment/traitcollection)：读取所属UIKit环境；[UIKit UIFontMetrics](https://developer.apple.com/documentation/uikit/uifontmetrics)：字体缩放适配。
- [Flutter ThemeExtension](https://api.flutter.dev/flutter/material/ThemeExtension-class.html)：扩展主题及copyWith/lerp；[Flutter MaterialApp.themeMode](https://api.flutter.dev/flutter/material/MaterialApp/themeMode.html)：明暗主题与system模式选择；[Flutter TextScaler](https://api.flutter.dev/flutter/painting/TextScaler-class.html)：系统文字缩放。
- [HarmonyOS 设计指南](https://developer.huawei.com/consumer/cn/design/)、[HarmonyOS 开发文档](https://developer.huawei.com/consumer/cn/doc/)：实现时根据目标SDK核实主题、资源、单位、文字缩放及无障碍的具体条目。入口链接不代表所有API已在目标版本验证。
