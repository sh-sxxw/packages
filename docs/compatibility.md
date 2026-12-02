# 兼容性、命名与交付决策

状态：theme 与 elements P0 的当前声明、覆盖和后续决策记录。两模块已有包与示例；用户新增的 TabBar/ALiquidGlassTabBar 对齐按[独立范围](elements-navigation-alignment.md)实施，其余 P1、交易组件和 route 暂不做。声明版本不等于该版本运行验收，实际命令、工具链和限制分别见 [theme 验证](theme-validation.md) 与 [elements 验证](elements-validation.md)。整体范围见 [需求](requirements.md)。

## 平台支持矩阵

| 维度 | 当前状态 | 实现前需要记录 |
| --- | --- | --- |
| Swift 实现策略与调用入口 | 已确认 UIKit 统一实现，SwiftUI 封装适配 | UIKit 产品可直接调用；SwiftUI 产品依赖对应 UIKit 实现，补充声明式状态、环境和宿主适配 |
| Apple 系统 | theme / elements SDK 声明 iOS/iPadOS 13；catalog 应用为 iOS 15 | 实际 iOS 26.2 模拟器运行；theme 三模块的历史覆盖与 elements 两模块的本轮 iOS 13 target 编译分别见对应验证记录。iOS 13/15 最低版本设备未运行，不声明原生 macOS/watchOS 支持 |
| Apple 工具链 | tools 5.9、Swift 5 language mode | 实际 Xcode 27.1 / Swift 6.4；未在 Swift 5.9 编译器运行。catalog 15 为当前应用目标工具链限制，不抬 SDK 下限 |
| Flutter 目标系统 | catalog 提供 Android/iOS/Web 工程 | theme 历史覆盖包括 Web 与 iOS；elements 本轮覆盖包/示例测试及 iOS 26.2 原生运行，明确保留掩码中文输入失败路径。Android、实机及真人拼音组合未验收，不因此声明 Web 或所有桌面平台通过 |
| Flutter 工具链 | Flutter >=3.41、Dart >=3.11 <4 | 实际 Flutter 3.47.7 / Dart 3.13.5；最低版本未单独验证，不引入 workspace 要求 |
| 鸿蒙设备 | API 12 Stage/ArkUI theme / elements HAR 与 catalog HAP | 实际运行环境为 API 26 模拟器；theme 历史验证与 elements 本轮控件交互分别记录。API 12 最低版本与实机运行未验证 |
| 鸿蒙工具链 | compatible/target 5.0.0(12) 工程声明不变 | 实际使用已有独立 CLI 26.0.0.865 / SDK API 26；HAR/HAP 原生编译、安装及运行通过，Hypium 状态单独见验证记录 |
| elements P0 | 复用各端现有 theme 的版本与 token，Swift SDK iOS 13、Flutter >=3.41/Dart >=3.11、鸿蒙 API 12 | 新增控件的构建、行为、桥接与设备运行独立记录在 elements 验证，不用 theme 的通过结果替代 |

本阶段不为选择技能或复用示例抬高最低系统。实现时将上述待定项转成明确矩阵，对每个依赖和 API 核对可用性；新增更高版本能力必须门控或给出符合目标范围的适配方案。

新增玻璃能力的兼容边界：Swift 保留现有最低系统并对原生玻璃做可用性分支；Harmony 默认 API 12 目标不变，官方 API 26 原生沉浸材质需要额外的宿主 target 26 配置，兼容与原生增强分别验收。Flutter 的第三方版本虽满足 Dart/Flutter 声明下限，其 iOS plugin 要求 15，因此隔离为可选扩展包；catalog 既有 iOS 15 目标保持。实际原生效果和最低版本运行覆盖以新增检查为准。

## 已知实现约束，不是本库版本决定

- SwiftUI 通过 UIViewRepresentable/UIViewControllerRepresentable 封装 UIKit，SwiftUI 页面按需通过 UIHostingController 接入 UIKit 容器。尺寸协商、环境桥接等具体 API 仍需按目标版本核对；本库不建立独立 NavigationStack 后端，也不因该 API 的版本门槛推定系统下限。[Apple UIViewRepresentable](https://developer.apple.com/documentation/swiftui/uiviewrepresentable)、[Apple UIViewControllerRepresentable](https://developer.apple.com/documentation/swiftui/uiviewcontrollerrepresentable)
- SwiftUI 封装具有与其 UIKit 底层相同的平台约束；只提供封装不会使 UIKit 控件在缺少 UIKit 的系统上可用。Core 的平台无关数据可用性与 UI 产品支持范围分别记录，不预先创建其他 UI 后端。
- 鸿蒙 theme 选择 API 12 的 WithTheme/CustomTheme 与 builder 按引用参数接入，不使用 API 20 darkColors 或 makeBinding 等新能力。已由当前 SDK 编译，最低版本运行仍待验证。[华为主题换肤](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/theme-skinning/)
- Flutter `ThemeExtension`、导航引擎及所有第三方依赖按实际选择核对版本；参考包下限不是新库下限。
- 当前参考 a_theme 声明 Dart `>=3.11.0 <4.0.0`、Flutter `>=3.41.0`；a_router 声明 Dart `>=3.10.0 <4.0.0`、Flutter `>=3.38.0`、go_router `^17.0.1`。这些只是 [参考快照](reference-audit.md) 的事实，不是本库配置。

## 各端适配要求（建议基线）

| 领域 | 要求 |
| --- | --- |
| 颜色与外观 | token 语义和标准值一致，保留各端系统外观、动态颜色与局部作用域接入 |
| 尺寸和字体 | Swift point/Dynamic Type、Flutter 逻辑像素、鸿蒙 vp/fp 分别映射；不关闭系统文字缩放来维持固定高度 |
| 触控与键盘 | 视觉高度、有效热区和邻近热区冲突分别验收；触屏、鼠标和键盘按实际目标平台覆盖 |
| 资源 | 默认平台字体回退；宿主自定义字体和文案显式注入，资源按所属包解析 |
| 导航 | 不把某端原生栈操作名字视作跨端同义；记录 modal、root、返回手势和状态同步差异 |
| Swift 复用 | UIKit 维护控件行为、主题解析与导航执行；SwiftUI 层只做封装，检验 Binding/环境/尺寸/资源清理，不重复维护实现 |
| 多窗口 | 以当前容器/UIContext/scene 为作用域，不寻找进程级唯一窗口或默认屏幕密度 |
| 验证 | 最低支持版本与当前工具链分别验证；浏览器和单平台编译不证明所有系统已通过 |

## 决策表

D01、D02、D06 已对本轮 theme 落地具体方案；P1、route、分发、许可和高级能力仍保持待定。D10 是用户已确认策略，不重新开放实现方式选择。

| ID | 事项 | 当前状态与方案 | 同步位置 |
| --- | --- | --- | --- |
| D01 | 各端最低系统、工具链与目标设备 | theme / elements P0 按上表声明，实际覆盖见各自验证记录；route 仍待定 | 本文、工程清单、验收 |
| D02 | 公开名称与命名空间 | theme 使用 SXXWThemeCore/UIKit/SwiftUI、sxxw_theme、@sxxw/theme；elements P0 使用 SXXWElementsUIKit/SwiftUI、sxxw_elements、@sxxw/elements。命名空间未发布注册，route 名称仍拟议 | 架构、公开 API、接入说明 |
| D03 | 具体首期控件及新增候选 | elements 本轮 P0 已确认；P1、Radio/单日日期等后续项仍另标 | elements、示例目录、验收 |
| D04 | route 首期详细范围与 Flutter 引擎 | 基础 Navigator 候选；复杂 Router/go_router 另评估 | route、依赖、示例 |
| D05 | 页面级模态、返回准入和高级路由 | 各端分别列支持与降级；高级能力不自动纳首期 | route、平台适配表、验收 |
| D06 | token 数据生成/校验方案 | 已落地：单一 theme.json，Python 3.9+ 生成三端数据、--check 检漂移、可选参考公共 API 独立核对 | theme、design、tools |
| D07 | 版本与分发 | 单仓多产品可独立消费；是否同步版本、包源与发布流程未定 | README、CHANGELOG、包元数据 |
| D08 | 新库许可与参考内容复用 | 新库未选许可证；参考三包为专有声明 | 根许可文件、来源与资源记录 |
| D09 | 多语言与日期能力范围 | 宿主提供文案；纯日期不隐式转 UTC；语言/日历覆盖未定 | elements、示例和测试 |
| D10 | Swift 实现与 SwiftUI 适配策略 | 已确认：UIKit 单一实现，SwiftUI 封装适配，以减少重复维护；控件、主题解析和导航执行复用底层，Core 保持平台无关。性能仍需实测，不把统一实现当作已有性能结果 | 架构、Swift 目标依赖、桥接规范与示例 |

日常、可逆的实现选择由后续任务上下文和工程事实决定；影响公开契约或上述范围的选择才需要补足信息。本文不引入逐项操作审批流程。

## 分发与兼容演进

建议 Swift 支持仓库根清单的远程 SPM 接入，Flutter 与鸿蒙各包保持独立公开入口。最终发布源、标签、包版本关联及凭据配置均尚未建立；不得从参考库复制私有源或发布凭据。

theme 的当前 API 与可选存储 envelope 已实现，各端各自 schema v1，不承诺跨端或旧参考偏好互读。后续变更保护已有消费方，必要迁移以明确输入/输出和失败恢复行为验证，不静默改义或只改断言。

theme 与本轮 elements P0 分别有独立 SPM/Flutter/HAR 产品及示例；不创建 route 产品或 LICENSE，不上传包或修改消费 App。
