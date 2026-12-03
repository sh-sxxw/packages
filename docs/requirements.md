# 三端统一组件库需求

版本：需求草案v0.1；更新日期：2026-12-03。当前提供elements P0、对应动画、TabBar/玻璃主底栏和[P1通用控件](elements-p1.md)，复用已验收theme。Swift为UIKit单一实现加SwiftUI封装，按SwiftUI/鸿蒙优先、Flutter最后的顺序验证；交易组件和route暂不实现。契约与实际覆盖见[elements接入](elements-implementation.md)、[P0验证](elements-validation.md)及[P1验证](elements-p1-validation.md)。

## 状态约定

| 标记 | 含义 |
| --- | --- |
| 已确认 | 用户在当前会话明确给出的范围或约束 |
| 建议基线 | 已讨论并写入本版文档的方案，供后续实现和评审使用；不等于用户逐项批准 |
| 待定 | 尚无足够信息固定的兼容性、命名或产品决策 |
| 后续 | 当前首期不纳入的能力，后续任务再决定 |

用户后续明确的选择同步更新本表及受影响模块。主题基础数据与实现策略已采用，elements P0 和 P1 通用控件已实现。具体行为见 [P1 契约](elements-p1.md)，实际覆盖见 [P1 验证](elements-p1-validation.md)，route 仍为后续方案。

## 已确认范围

1. 使用 `sh-sxxw/packages` 作为统一组件库仓库。
2. 分别实现 Swift、Flutter、HarmonyOS 三端的 `theme`、`elements`、`route`。
3. Swift 组件统一使用 UIKit 实现，SwiftUI 做封装适配以减少重复维护。支持 UIKit 直接调用与 SwiftUI 封装调用，不为同一组件维护两套实现。
4. elements 首期仅通用控件；交易组件后续考虑。
5. theme 与 elements 的内容和样式参考原 `broker_app/a_packages/` 所指的组件库；实际本地来源及快照见 [参考审计](reference-audit.md)。
6. theme 已实现并结束专项检查。当前交付包含 elements P0 基础控件及对应动画、TabBar/玻璃主底栏和 P1 通用控件。三端复用 theme。交易组件和 route 后续再议。
7. example 的交互、布局与样式同样参考 `a_elements`，包括目录、组件专页、分组预览、状态对照及可操作控制，不只参考控件本体。

## 总体成功条件（建议基线）

- 三端按模块选择 theme、elements、route；elements 依赖 theme，route 独立。SwiftUI 调用入口依赖其封装的 UIKit 产品，不是独立渲染实现。
- 相同语义的 token、控件状态、事件和导航结果有可核对的共同契约；不要求跨语言签名相同或系统字体逐像素一致。
- Swift 控件的样式、交互、布局和绘制由 UIKit 单一实现；SwiftUI 层只负责声明式接入与桥接。Flutter 和 ArkUI 仍各自实现对应能力。主题解析与导航执行复用 UIKit 层，平台无关的 token/路由数据 Core 不受此限制。
- 模块不反向依赖宿主业务。文案、数据、业务动作、认证、页面构建和业务服务由宿主注入并管理。
- 主题按作用域注入，导航按窗口/容器实例化，避免进程唯一的当前主题或当前导航栈。
- 接入文档和示例能说明单模块使用、组合使用、生命周期及失败/取消路径；SwiftUI 示例验证实际封装接入，UIKit 与混合示例消费同一套实现。
- 真实行为、布局和原生集成分别验证，具体证据要求见 [验收](acceptance.md)。

## 模块职责（建议基线）

| 模块 | 首期职责 | 不承担的宿主职责 |
| --- | --- | --- |
| theme | 设计 token、标准明暗配方、品牌/字体覆盖、局部主题、模式与偏好适配 | 业务状态推断、账户/交易颜色决策、强制全局换肤、应用级服务初始化 |
| elements | 通用控件、交互状态、类型化选择、组件级弹层与无障碍 | 网络请求、业务校验、页面路由表、认证、钱包状态推断 |
| route | 路由注册、导航操作、参数、结果、实例与取消/销毁生命周期 | 页面业务、登录实现、系统域名/协议配置、自动寻找全局窗口 |

依赖为 `elements → theme`；route 独立于二者。宿主组合模块。完整结构见 [架构](architecture.md)。

## theme 首期建议

- 以当前黑白 UI Kit 标准为设计基线，分开记录基础、语义和组件 token。
- 模式为 system/light/dark，支持品牌、字体、局部主题和组件显式覆盖。
- 排版、间距、圆角、层级、动效与减少动画共同定义；跨端单位映射保留系统文字缩放。
- 宿主持有主题实例和可选持久化适配器；慢恢复、快速连续修改、保存失败与释放分别有确定行为。
- 换肤更新已显示控件、复用内容与弹层，保留宿主拥有的值、输入和导航状态。
- SwiftUI 主题环境将配置传给同一 UIKit 解析/控件实例，不另行维护独立配方、状态色或排版规则。
- 运行时主题编辑器/草稿管理列为后续，主题目录和预览放在示例应用。

精确档位、覆盖优先级、参考差异和状态测试见 [theme 规范](theme.md)。

## elements 首期范围

用户先确认本轮 P0 基础控件，随后明确追加 TabBar 标签动画与 `ALiquidGlassTabBar` 主底栏对齐；MainTabBar 指该玻璃主底栏的使用场景。优先 SwiftUI 封装和鸿蒙 UI；Flutter 可直接复用 a_elements 相关代码，最后验收。2026-12-03 用户进一步授权 P1 通用控件，具体范围与受控/日期/输入/浮层契约见 [P1](elements-p1.md)，不据旧 P0 结果宣称新能力已通过。具体能力与适配差异见 [elements](elements.md) 和[导航外观对齐](elements-navigation-alignment.md)。

用户追加确认：example 的交互、布局和样式参考 `a_elements`，各控件对应动画也纳入迁移。按参考的真实入口分别对齐时长、曲线和中断行为；Swift 的动画仍只由 UIKit 实现，SwiftUI 转发状态与减少动画环境。具体[动效配方](elements-motion.md)与[当次验证](elements-validation.md)分别记录；新增玻璃主底栏是明确指定范围，该次追加不自动扩展其它能力；P1 由 2026-12-03 新指令单独纳入，交易与 route 仍不做。

| 类别 | 已交付 P0 | 本轮 P1 |
| --- | --- | --- |
| 操作 | Button、IconButton | 本轮无新增 |
| 输入 | Input、SearchInput、安全文本输入 | 数字串格式化、InputPair、局部动作 |
| 选择 | Checkbox、Switch、Segmented | RadioGroup、混合态 Checkbox |
| 数值/日期 | — | Slider、DateRangePicker、单日 DatePicker |
| 展示 | Card、状态 Badge、Divider | 计数/圆点 Badge |
| 状态 | 通用 Empty、StateView、Skeleton、圆形加载 | 线形与确定进度 |
| 弹层 | Dialog、底部 Sheet、ChoiceSheet、Menu | Popup/Popover、Tooltip |
| 导航外观 | AppBar、受控 TabBar | 本轮无新增 |
| 布局 | Overlay、局部层级 | 本轮无新增 |

RadioGroup、单日DatePicker、线形/确定Progress及计数/圆点Badge已纳入P1，是本库新增的通用能力；独立Divider和圆形不定Progress已在P0提供。它们不能冒称参考库已有同名独立实现。Toast/a_toast不在本轮范围，也不属于a_elements导出。

控件必须明确定义控制权、外部值更新、事件、禁用/loading、取消、输入法、焦点、RTL、大字号和资源释放。详细矩阵及新增/通用化标记见 [elements 规范](elements.md)。

SwiftUI 层封装已选 UIKit 控件，适配 Binding、事件、Environment、尺寸协商与清理。对同一控件不另写 SwiftUI View/Style 绘制和交互逻辑；组合宿主内容和桥接对象属于适配职责。稳定身份、更新既有实例、输入法保留、事件去重和防反馈循环列入封装验收。

## route 首期建议

- 定义路由 ID、页面实例 ID、参数与重复注册检查。
- 提供 push/pop/popTo/replaceTop/resetStack 与页面级 present/dismiss 的语义。
- 明确根边界、目标不存在、相同目的地多实例、转场并发和容器销毁。
- 导航提交与页面返回分阶段；有值、正常无结果关闭、拒绝、取消、失败分别处理。
- 提交前支持可取消的准入检查；迟到回调失效，每个结果只结算一次。
- 原生返回、交互手势及取消与路由状态同步；各端无法覆盖的路径明确说明支持范围。
- Swift 统一通过 UIKit 导航容器执行；SwiftUI 封装转发请求、观察结果并接入 SwiftUI 页面，不创建第二套 NavigationStack/path 状态源。

Flutter 导航引擎、页面模态的各端适配和高级能力仍需按 [route 规范](route.md) 与 [兼容性](compatibility.md) 定稿，不默认整包采用 a_router 或 go_router。

## 首期之外

| 能力 | 状态与原因 |
| --- | --- |
| 订单簿及其他交易组件 | 后续；用户明确首期仅通用控件 |
| 钱包连接空态、交易色与精度规则 | 后续领域扩展；基础控件不内建这些业务语义 |
| 特定品牌加载动画 | 后续候选，不作为通用默认 |
| 运行时主题编辑器 | 后续，首期以基础主题及示例预览为主 |
| 复杂深链、登录恢复/回跳、多 Tab 栈协调、分栏、WebView、浏览器历史、导航恢复、代码生成 | 可选扩展，尚未纳入首期核心 |
| 跨平台组件渲染引擎、自动迁移消费 App | 未提出的范围，不纳入本版 |

## 待定决策

theme 的声明版本、公开名称、封装接口和存储格式已落地，实际覆盖见验证记录；分发/许可、最低版本运行验收、补充控件及高级路由范围仍在 [兼容性与决策表](compatibility.md) 维护。Swift 的 UIKit 实现与 SwiftUI 封装策略已确认，不再列为待定。未定信息不能由技能示例、参考包版本或拟议目录自动补全。
