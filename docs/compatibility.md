# 兼容性、命名与交付决策

状态：已确认范围与待定决策记录；不是工程支持声明。当前没有可运行包、最低版本清单、CI 结果或安装承诺。整体范围见 [需求](requirements.md)。

## 平台支持矩阵

| 维度 | 当前状态 | 实现前需要记录 |
| --- | --- | --- |
| Swift 实现策略与调用入口 | 已确认 UIKit 统一实现，SwiftUI 封装适配 | UIKit 产品可直接调用；SwiftUI 产品依赖对应 UIKit 实现，补充声明式状态、环境和宿主适配 |
| Apple 系统 | 待定 | iOS/iPadOS 及其他 UIKit 可用目标的范围与最低版本；不因 SwiftUI 可用就声明原生 macOS/watchOS 等支持 |
| Apple 工具链 | 待定 | Swift language mode、SPM tools version、Xcode/SDK、测试工具可用性 |
| Flutter 目标系统 | 待定 | Android/iOS/Web/各桌面平台分别声明；Flutter 不自动等于覆盖全部平台 |
| Flutter 工具链 | 待定 | Dart/Flutter 下限、依赖兼容范围、是否使用 workspace、测试与构建命令 |
| 鸿蒙设备 | 待定 | 手机、平板及其他设备形态是否纳入，Stage/ArkUI 工程配置 |
| 鸿蒙工具链 | 待定 | compile/compatible SDK、DevEco/Hvigor/OHPM、ArkTS 与状态管理方案 |

本阶段不为选择技能或复用示例抬高最低系统。实现时将上述待定项转成明确矩阵，对每个依赖和 API 核对可用性；新增更高版本能力必须门控或给出符合目标范围的适配方案。

## 已知实现约束，不是本库版本决定

- SwiftUI 通过 UIViewRepresentable/UIViewControllerRepresentable 封装 UIKit，SwiftUI 页面按需通过 UIHostingController 接入 UIKit 容器。尺寸协商、环境桥接等具体 API 仍需按目标版本核对；本库不建立独立 NavigationStack 后端，也不因该 API 的版本门槛推定系统下限。[Apple UIViewRepresentable](https://developer.apple.com/documentation/swiftui/uiviewrepresentable)、[Apple UIViewControllerRepresentable](https://developer.apple.com/documentation/swiftui/uiviewcontrollerrepresentable)
- SwiftUI 封装具有与其 UIKit 底层相同的平台约束；只提供封装不会使 UIKit 控件在缺少 UIKit 的系统上可用。Core 的平台无关数据可用性与 UI 产品支持范围分别记录，不预先创建其他 UI 后端。
- 鸿蒙 `WithTheme` 有 API 版本门槛，离线指南与新重载也有版本差异；是否使用需按选定 SDK 核对，不据此直接把本库下限定为 API 12 或更高。[华为主题换肤](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/theme-skinning/)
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

D01–D09 仍为待定，D10 已由用户明确选择。Swift 封装的具体 API 和版本适配需要设计，不重新开放已经确认的实现策略。

| ID | 事项 | 当前状态与方案 | 同步位置 |
| --- | --- | --- | --- |
| D01 | 各端最低系统、工具链与目标设备 | 不预设；以实际消费需求和开发环境决定 | 本文、工程清单、CI、验收 |
| D02 | 公开名称与命名空间 | Swift 暂用 SXXW；Flutter 暂用 sxxw_；鸿蒙包 scope 未定 | 架构、公开 API、接入说明 |
| D03 | 具体首期控件及新增候选 | elements 两批清单为建议；Radio/单日日期等新增项另标 | elements、示例目录、验收 |
| D04 | route 首期详细范围与 Flutter 引擎 | 基础 Navigator 候选；复杂 Router/go_router 另评估 | route、依赖、示例 |
| D05 | 页面级模态、返回准入和高级路由 | 各端分别列支持与降级；高级能力不自动纳首期 | route、平台适配表、验收 |
| D06 | token 数据生成/校验方案 | 统一设计数据，受控生成或差异检查；工具语言未定 | theme、design、tools |
| D07 | 版本与分发 | 单仓多产品可独立消费；是否同步版本、包源与发布流程未定 | README、CHANGELOG、包元数据 |
| D08 | 新库许可与参考内容复用 | 新库未选许可证；参考三包为专有声明 | 根许可文件、来源与资源记录 |
| D09 | 多语言与日期能力范围 | 宿主提供文案；纯日期不隐式转 UTC；语言/日历覆盖未定 | elements、示例和测试 |
| D10 | Swift 实现与 SwiftUI 适配策略 | 已确认：UIKit 单一实现，SwiftUI 封装适配，以减少重复维护；控件、主题解析和导航执行复用底层，Core 保持平台无关。性能仍需实测，不把统一实现当作已有性能结果 | 架构、Swift 目标依赖、桥接规范与示例 |

日常、可逆的实现选择由后续任务上下文和工程事实决定；影响公开契约或上述范围的选择才需要补足信息。本文不引入逐项操作审批流程。

## 分发与兼容演进

建议 Swift 支持仓库根清单的远程 SPM 接入，Flutter 与鸿蒙各包保持独立公开入口。最终发布源、标签、包版本关联及凭据配置均尚未建立；不得从参考库复制私有源或发布凭据。

公开参数、结果、序列化数据和持久化偏好一旦实现，需要记录版本与兼容策略。变更时保护已有消费方，必要迁移以明确的输入/输出和失败恢复行为验证，不静默改义或只改断言。

本次没有创建 LICENSE、Package.swift、pubspec.yaml、OHPM/Hvigor 配置，也没有上传包或修改消费 App。
