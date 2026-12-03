# 参考库审计记录

核实日期：2026-12-01。本文记录事实与来源。当前 theme 已依据设计值独立实现，实际验证另见 [theme 记录](theme-validation.md)，没有整包迁移参考实现或发布组件。

## 来源快照

| 项目 | 核实结果 |
| --- | --- |
| 用户给出的来源 | `broker_app/a_packages/` 的部分组件实现与样式 |
| 实际本地位置 | `/Users/dbb/Apex/broker/a_packages/`；调研时 `broker_app/a_packages/` 子目录不存在 |
| 源码快照 | `3c256f1dc2d470e3b9d7fe788f2d295528708e25`；本轮检查工作区无改动 |
| 主参考包 | a_theme、a_elements |
| route 候选来源 | a_router；用户尚未要求整包沿用 |
| 包元数据声明的仓库 | `https://github.com/omni-broker/a_packages`，仅作为参考来源声明，不是本库交付目标 |
| 新库目标 | `https://github.com/sh-sxxw/packages` |

可在上述参考快照中定位本文所列相对路径。后续参考库变化不自动改变本库基线；采用变更时更新快照及受影响契约。

## 实际能力与处理方式

| 来源事实 | 定位（相对参考仓库） | 本库处理 |
| --- | --- | --- |
| 默认是 Chain-Web 黑/亮 UI Kit；standard 配方与宿主自定义共存 | `a_theme/docs/defaults.md`、`a_theme/lib/src/defaults.dart` | 作为视觉建议基线，不把历史 Broker 业务主题当默认 |
| 标准字体、间距、圆角、层级和动效有公开 token | `a_theme/lib/src/typography.dart`、`spacing.dart`、`foundations.dart` | 按 theme 规范核对标准与兼容项 |
| 主题实例由宿主持有，模式、存储和恢复规则已拆分 | `a_theme/lib/src/controller.dart`、`settings.dart`、`appearance.dart` | 参考所有权和竞态行为，不继承旧存储键或自动迁移数据 |
| a_elements 同时含通用及领域组件 | `a_elements/lib/src/export.dart` | 以真实导出盘点，按 elements 清单选择 |
| 空态带 walletConnected、钱包图标和默认 No data | `a_elements/lib/src/feedback/empty.dart` | 新基础空态由宿主提供内容/图标，移除钱包默认语义 |
| OrderBook 默认 quote 为 USDC，并依赖精度/交易显示规则 | `a_elements/lib/src/data_display/order_book/order_book_view.dart` | 交易组件后续处理 |
| MagicCubeLoader 使用特定品牌素材 | `a_elements/docs/integration.md` | 不作为通用默认品牌动画 |
| Toast/Push 是 example 使用独立 a_toast 的展示 | `a_elements/docs/api.md`、`a_elements/example/` | 不描述成 a_elements 已有导出；Toast 只列补充候选 |
| AppBar/TabBar/菜单属于导航外观 | `a_elements/lib/src/navigation/` | 不因此把业务路由放进 elements |
| a_router 基于 go_router，独立于 theme/elements | `a_router/pubspec.yaml`、`a_router/lib/src/router.dart` | 只参考行为，不据此选择引擎、单例或生成器 |

## 差异与迁移边界

1. `a_theme/docs/defaults.md` 称亮色 Content-Disabled 继承暗色，但 `a_theme/lib/src/colors.dart` 的实际值为暗 `#6f6f78` / 亮 `#6f7b89`。本版建议以快照源码值作为 token 基线，后续调整应显式记录，不复制陈旧说明。
2. UI Kit 断点为 768/1024/1280，按 `<=` 上限分类；设计编辑 controller 为 600/840，按 `<` 分类。用途不同，不能合并为同一套跨端断点。编辑器不纳首期。
3. `AInput/ATextField`、`ASlider/APercentSlider`、标准/紧凑 Checkbox 是不同历史接口；不自动合并或兼容所有旧 API。两个 Slider 的值域分别为 0–100 与 0–1，新通用契约需独立明确。
4. RadioGroup、独立单日 DatePicker、Divider、统一 Progress API、计数/圆点 Badge 不能从现有导出认定为已有同名控件。参见 [elements 的候选标记](elements.md)。
5. 参考 DateRangeModel 允许日期归一化，部分有效性/范围由宿主负责；新库若增加严格验证，是新增契约，不是已有实现证明。
6. 部分按钮视觉档位较小且使用 shrinkWrap；视觉值不证明移动触控热区合格，需分别验收。
7. 参考包使用 Cloudsmith 私有 hosted 地址及其他依赖。本库不继承该源、包版本、凭据、业务依赖或工具链下限。
8. a_router 的 Shell、单一活跃实例、Web 入口、代码生成和 manifest 不能自动成为三端需求；各端状态和返回通知存在差异，见 [route](route.md)。

## 来源与许可事实

实际读取 a_theme、a_elements、a_router 各自的 `LICENSE`，三者均写有 `Proprietary. All rights reserved.`，不是开源许可声明。此前 theme 与 P0 基线按用户要求记录设计值并独立编写，没有复制参考组件源码、控制器、字体或品牌资产。用户随后明确允许 Flutter 直接使用 a_elements 相关代码，本次 TabBar/ALiquidGlassTabBar 迁移按该授权保留来源快照与版权，不将参考代码改标 MIT/Apache；Swift 与鸿蒙继续独立适配。本库仍未选择整体许可证。

本库的许可、允许复用的具体内容和资源来源仍在 [待定决策 D08](compatibility.md) 中。未来采用实际代码或资源时，逐项保留来源、许可和必要通知；不因可读取本地文件或使用相同平台而推断可任意再分发。

参考库不内置 Satoshi 字体；新库字体由宿主提供或回退平台默认。品牌图标、字体和第三方效果库分别记录，不把示例依赖带入生产依赖。

### Swift 与 Flutter example 的中文字体资源

Swift ThemeCatalog 在系统字体无法映射中文时启用回退；Flutter catalog 由示例宿主显式注入相同字体。两端资源均来自 [Google Fonts 的 Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc)，不是参考库字体。完整可变字体为 17,772,300 字节，SHA256 为 `a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da`；`wght` 轴覆盖 100…900。来源元数据记录 Noto CJK commit `523d033d6cb47f4a80c58a35753646f5c3608a78`。

资源保留原始字体、版权声明和 SIL Open Font License 1.1；资源位置与注入方式见 [Swift example](../swift/Examples/ThemeCatalog/README.md) 和 [Flutter example](../flutter/examples/catalog/README.md)。该许可适用于字体资源，不据此改变本库其他代码的许可状态。字体仅属于示例应用，不加入 SPM/Flutter SDK 资源或生产依赖，运行时不下载字体。

## 本库已确认的 Swift 实现方式

用户已选择 Swift 组件统一采用 UIKit 实现，SwiftUI 提供封装适配，以减少重复维护。参考库的 Flutter 组件只提供设计和行为依据，不决定 Swift 的渲染框架；本版已用此选择取代早期双原生实现建议。

Swift 的主题解析由 UIKit 层维护，SwiftUI 接入同一实例；本轮 elements 采用该单一实现方式，仍不实现导航执行器。来源事实与快照不因此改变。统一实现是维护策略，不代表已有性能优势结论；详细依赖与桥接边界见 [架构](architecture.md)。

## theme 已采用的数据

[统一 JSON](../design/tokens/theme.json) 包含66基础色、112组件角色、27通用语义色和133标量；4个trade语义字段不进入新主题API，原CSS色名中的涨跌色只保留设计值。旧兼容档位不纳标准。三端由同一生成器输出，生产运行不依赖参考仓。

除解析核对以外，[独立审计工具](../tools/tokens/audit_reference.py)通过临时Flutter宿主只读调用参考包公共API，将两模式410个颜色向量、266标量和CSS名与canonical逐项比较。本轮已经实际通过；该结果证明设计数据对齐，不能替代各端代码、布局或设备验收。

## 查阅边界

本文仅核实参考规范、导出和关键源码存在及其行为描述。旧测试报告、历史 JSON 和示例截图不证明新库通过任何构建或业务验收。后续检查按 [验收规范](acceptance.md) 执行。

## elements P0 本轮采用范围

用户确认本轮只完成 [P0 的 20 组通用能力](elements-implementation.md)，不迁移参考包全部导出。参考同一快照的 `lib/src/actions/`、`data_entry/input/`、`checkbox/`、`switch.dart`、`segmented.dart`、通用 `data_display/`、`feedback/`、`layout/` 和 `navigation/`；同时核对对应 Input、Checkbox、Switch、Segmented、Skeleton、Dialog/Menu、AppBar 和 TabBar 文档。

沿用现有 theme 组件颜色角色与基础参数；参考尺寸、间距、圆角是配方依据，不复制原始 SVG/字体。P0 基线的 Flutter 控件为独立实现；后续 TabBar/ALiquidGlassTabBar 按用户明确授权复用相关参考代码并保留来源，见下文。Swift 采用 UIKit 单一实现，SwiftUI 只桥接；HarmonyOS 采用 ArkUI/API 12 兼容能力。图标使用平台或本库简单几何，空态图形由宿主提供，不复制钱包或品牌插画。

本轮明确适配差异：移动触控热区与紧凑视觉独立；字体继承宿主 theme，不照搬 Segmented 的固定 Inter 栈；空选择列表有效收起，缺失值不选首项，重复值在 release 也拒绝；SkeletonView 保留原内容实例并隔离 loading 中的交互/语义，与参考卸载内容的行为不同。Swift/Flutter 保留泛型值，ArkUI 使用稳定 ID 与完整选项数据，不跨 @Prop 边界承诺对象引用身份。这些是本库契约，不宣称参考实现已有同样保证。

Divider 与独立不定 Progress 是本库新增的通用封装，Empty/StateView 去除钱包语义。Date/DateRange、Slider、Popover、混合态和计数角标在该 P0 批次未纳入，现由用户于 2026-12-03 授权 [P1](elements-p1.md)继续实施；订单簿、MagicCube、Toast/Push 以及路由样例不进入本轮。液态玻璃主底栏已由后续明确指令纳入，具体契约见[导航外观对齐](elements-navigation-alignment.md)，实际覆盖以 [elements 验证记录](elements-validation.md) 为准。

用户随后明确要求迁移各控件对应动画。已继续核对同一快照的 Checkbox、Switch、Segmented、Input、TabBar、Skeleton 和实际弹层调用入口，配方见[动画迁移](elements-motion.md)。居中确认弹窗、通用贴底面板、选项 Sheet 分别使用其实际入口的不同配方，不统一套用同一种动画。继承 Material 默认的部分另核对本机 Flutter primary SDK；这是来源与实现依据，新增动画是否通过以本库当次测试为准。

玻璃主底栏的来源为 `a_elements/lib/src/navigation/liquid_glass_tab_bar.dart` 和 `liquid_glass_widgets 1.17.2`。只有第三方包为 MIT（Sebastian Degenaar），不把其许可扩大到 a_elements 的 proprietary 封装。核对该版本底栏实现确认：magnification 1.15 是按按压强度与指示器邻近程度缩放内容，不是背景镜头采样倍率。参考文档中的历史 GPU benchmark 属于其原工程，不作为本库性能证据。

## P1 通用控件参考增量（2026-12-03）

快照仍为 `3c256f1dc2d470e3b9d7fe788f2d295528708e25`，只读核对 `a_elements/lib/src/data_entry/` 与 `feedback/popup/` 的实际源码。完整选定契约见 [P1](elements-p1.md)，本段不代表已验收。

- `compact_checkbox.dart:120–128` 的实际循环为 false→true→mixed→false；本库新三态遵循该循环，P0 Bool 接口保持。
- `slider/slider.dart` 的视觉和运动可参考，但其 defaultValue/0…100 非受控入口与 `percent_slider.dart` 的受控0…1/四等分不同。本库采用通用 min/max/value/step 和独立 start/change/end/cancel，剔除业务比例。
- `date_range_picker` 触发器/面板为160/120ms和268宽等配方；参考第二个有效端点即回调关闭，DateTime还能归一化非法日。本库严格 CivilDate、草稿确认/取消、禁用日期集合是增强契约，不冒称原行为。
- `a_popup.dart` 直接 portal show/hide，未提供自己的300ms动画。Info/Segment复用同一定位层；Tooltip是组合能力而非独立导出。
- `input_number_format.dart` 分离规范串与显示串，保留组合输入及编辑草稿，按规范字符数映射选区；不计算金额、精度、余额或上下限。Input Pair参考240+8+96宽度和窄宽换行。
- Radio、单日DatePicker、确定/线形Progress、Count/Dot Badge没有独立同名参考；继续复用本库theme并注明新增。参考状态ABadge不重命名为计数角标。Toast/a_toast、交易与route均不迁移。
