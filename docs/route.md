# route 需求与行为契约

状态：需求整理，尚无实现。用户已确认统一库包含 `route`，Swift 统一由 UIKit 实现、SwiftUI 通过封装复用；本文的操作、结果模型、首期能力和具体桥接方案仍为建议基线，尚未逐项确认为公开 API。方法名称用于说明行为，不代表三端必须采用相同签名。

总体范围以 [需求](requirements.md) 为准，拟议包与目录见 [架构](architecture.md)，版本门槛见 [兼容性](compatibility.md)。本文不把参考库 `a_router` 的全部能力、单例、依赖版本或生成方式直接纳入新库。

## 职责与依赖

`route` 负责导航意图、目标定位、请求生命周期、页面与模态返回语义以及各端导航容器适配。它独立于 `theme` 和 `elements`，不提供业务页面、登录页面、WebView、网络服务或业务 SDK。

宿主创建页面并组合三个模块。页面级模态的呈现、关闭和返回等待归 route/宿主；[elements](elements.md) 中的组件级菜单、提示、确认框等可以独立使用，不反向依赖 route。需要将某个组件用作页面级模态时，由宿主提供适配或呈现回调，不在两个包之间增加循环依赖。

三端统一目标身份、参数约束和可观察行为；页面构建、平台容器类型及语言签名采用各端合适的方式。Swift 的执行权威统一在 UIKit 层，SwiftUI 封装复用该执行流程；这不改变 Flutter 与 HarmonyOS 的引擎选择和适配范围。

## 身份、容器与所有权

| 概念 | 建议契约 |
| --- | --- |
| 路由定义 ID | 标识可构建的目标及其参数声明；在其注册范围内唯一。相同 ID 可以创建多个页面实例 |
| 容器 ID | 标识一个窗口、scene 或独立导航栈；请求必须通过注入的实例或显式容器引用找到目标 |
| 请求 ID | 每次导航意图的独立身份，包括重复打开同一路由的请求；用于取消、关联事件及忽略迟到回调 |
| 页面实例 ID | 每次实际创建的页面或模态实例的身份；用于返回等待、popTo 和移除追踪，不能只用路由 ID 代替 |
| 根边界 | 宿主为容器声明的初始根页面或等价根内容；普通返回不能越过该边界 |
| 返回句柄 | 可等待特定页面实例的终态；不持有另一个容器的导航权限 |

禁止进程唯一的当前路由器、当前窗口、当前导航栈。允许同一应用同时存在多个容器，各自持有注册范围、原生栈、待处理请求、呈现层和释放状态。

宿主拥有容器及注入的认证、链接和服务对象；route 只释放自己创建的监听、任务和适配器资源，不销毁宿主服务。释放需要幂等；旧容器的异步任务不得访问后来创建的容器。释放一个容器不影响其他容器。

## 首期建议范围

首期核心建议包括：目标注册与参数校验；push、pop、popTo、replaceTop、reset、present、dismiss；提交前异步 guard；请求取消；页面结果；明确的失败和无操作状态；多容器隔离及基本原生交互追踪。

目标注册应能拒绝重复定义、未绑定目标和无效参数声明。注册是否冻结、是否需要模块组合或动态增删，留待引擎与实际调用方确定；不因为参考库使用初始化期冻结，就直接限制新库。

## 操作语义

下表描述建议的逻辑栈，不要求直接暴露平台栈对象。页面级模态存在时，pop/popTo 不隐式穿透模态去修改其下层栈；调用方先明确 dismiss，或明确选中具备独立导航栈的模态容器。多层模态及模态内部嵌套导航不自动纳入首期。

| 操作 | 提交后的行为 | 根边界、缺失目标与等待结果 |
| --- | --- | --- |
| push(target) | 在指定容器当前页面之后创建新页面实例，保留来源历史 | 未注册目标或参数不符则失败且不改变栈；返回的新句柄等待该实例退出 |
| pop(result?) | 移除指定容器当前非根页面；可显式传回业务值 | 位于根时为 `noOp(rootBoundary)`；有值返回与无结果关闭分别结算；不跨窗口或隐式关闭页面级模态 |
| popTo(instanceID) | 保留目标实例，移除其上方页面 | 目标已在栈顶为 `noOp(alreadyAtTarget)`；目标不存在或属于其他容器则失败且不改变栈；被批量移除的页面逐个以无结果关闭结算，不把同一个业务值广播给所有等待者 |
| replaceTop(target) | 用新页面实例替换当前非根页面；旧页面不再可返回，之前的其他历史保留 | 根位置建议为 `noOp(rootBoundary)`，更换根使用 reset；目标错误时不先移除旧页面；旧句柄以 `closedWithoutResult(replaced)` 结算 |
| reset(rootTarget) | 更换本容器逻辑根，清除原返回历史及其页面级模态 | 验证与 guard 在修改前完成；原实例以 `closedWithoutResult(reset)` 结算；其他容器不变；不是应用退出或业务环境销毁 |
| present(target) | 创建本容器拥有的页面级模态实例，保留其下层页面与历史 | 未注册目标失败；首期已有模态时建议返回明确的 `modalBusy`，不自动覆盖或叠加；句柄等待模态结束 |
| dismiss(modalID?, result?) | 关闭指定模态，或未指定时关闭本容器当前模态；不顺带 pop 下层页面 | 未指定且无模态为 `noOp(noPresentation)`；显式 ID 不存在或跨容器则失败；有值、无结果及显式取消分别结算 |

`noOp` 表示合法请求在当前状态没有可执行变化，不伪装成失败，也不产生新页面句柄。未知路由、无效参数、错误容器、缺失显式目标和适配器错误是失败，不能静默导航到默认首页。

reset 的目标栈应明确且可观察，但不预先承诺所有原生引擎均能对已提交的多步 UI 操作提供事务回滚。若平台需要组合原生调用，先完成全部静态验证和准入，再提交；提交中的异常要报告实际阶段与可观察状态，不能声称恢复了未验证的旧栈。

## 导航提交与页面返回

提交请求和等待页面结果是两个阶段，不能用一个 nullable 值同时表示成功、用户取消和错误。

| 阶段 | 建议的类型化结果 | 含义 |
| --- | --- | --- |
| 请求 | `committed(handle?)` | 适配器已接受并提交本次操作；不等于目标可见、动画结束或业务成功 |
| 请求 | `noOp(reason)` | 合法但没有栈变化，例如根部 pop 或已经位于 popTo 目标 |
| 请求 | `denied(reason)` | guard 明确拒绝，例如宿主决定当前不准进入；没有导航副作用 |
| 请求 | `cancelled(reason)` | 提交前显式取消、请求过期或容器释放；不再使用迟到的准备结果 |
| 请求 | `failed(error)` | 目标、参数、guard 执行或原生适配出错；记录发生阶段 |
| 页面等待 | `returned(value)` | 页面明确返回业务值；false、0、空字符串等仍是有值结果 |
| 页面等待 | `closedWithoutResult(reason)` | 页面正常退出但未返回业务值，例如系统返回、普通关闭或被 replace/reset 移除 |
| 页面等待 | `cancelled(reason)` | 页面显式报告取消，或容器释放使等待失效；与无结果关闭有别 |
| 页面等待 | `failed(error)` | 已提交后发生可观察且关联到此页面实例的执行错误 |

各端用合适的枚举、泛型结果或等价显式状态表达，不强制相同的类型名称。无结果使用独立状态，不把平台的 null/nil/undefined 当作业务值。若业务本身需要表达“返回一个空值”，应采用明确的业务封装。

guard 拒绝为 `denied`；guard 抛出或返回不可处理错误为 `failed(guardError)`；等待 guard 时取消则为 `cancelled`。三者不可合并。普通系统返回默认是无结果关闭；只有宿主明确配置的取消动作才产生业务取消，库不依据按钮文案猜测用户意图。

replaceTop/reset/popTo 等操作的请求结果在提交后完成，被移除页面原有句柄分别结束。push/present 的请求提交结果也无需等到页面关闭，返回句柄再承担页面结果等待。原生可见性、动画完成与业务埋点如有需要由独立观察事件表达。

## 异步 guard、取消与回调

首期 guard 建议覆盖 push、replaceTop、reset、present 等前进或替换请求；返回拦截是另一项能力，不能声称提交前 guard 自动覆盖系统返回、侧滑和模态遮罩关闭。

1. 建立包含请求 ID、容器、目标、操作和参数的请求快照，完成目标与参数校验。
2. 执行宿主 guard。准入依赖、认证恢复与登录流程由宿主提供；库不自动打开登录页。
3. guard 返回后检查请求是否已取消、容器是否仍有效及宿主提供的有效性条件，再提交到原生适配器。
4. 最后一次有效性检查与原生提交之间不得插入无关的异步等待；若平台提交本身异步，适配器负责标记提交边界和处理竞争。
5. 提交结果与页面终态各最多交付一次，完成即移除取消回调、观察和不再需要的引用。

取消 A 请求不默认取消 B 请求。同一路由的重复请求不自动合并；需要“仅保留最近一次”等策略时由宿主明确选择。对同一容器的原生栈修改应有确定的顺序，不能因多个 guard 完成顺序不同而产生未定义的并发修改。

请求取消只阻止尚未提交的操作及迟到提交；**不回滚已经提交的原生 UI**。取消页面结果的等待也不等同于 pop/dismiss。要关闭已显示页面，应发出独立的显式关闭操作。第三方服务的实际取消能力由宿主负责，忽略迟到回调不等于停止了其底层工作。

迟到的 guard、动画、原生返回或业务回调必须通过请求/页面实例身份判断归属，不得再次交付终态、重建已释放容器、重新导航或影响其他实例。提交后才发生的错误进入对应完成句柄或错误观察事件，不能把已交付的 `committed` 再交付为第二个请求结果。观察回调自身异常也不能触发重复提交或重复结算。

## 返回按钮、手势与呈现生命周期

建议的默认返回策略是：处理当前容器最上层页面级模态，再处理当前页面栈；到达根边界后交给宿主系统行为。由哪个容器接收系统返回取决于宿主当前焦点与原生容器关系，库不在进程内寻找“最后打开的窗口”。

交互式返回/关闭手势开始时不结算句柄；手势完成且页面确实移除后结算，手势取消则保留页面与等待。不能把“收到返回按钮事件”“页面暂时隐藏”或“转场开始”当作页面已经关闭。模态下的页面仍可存在，前后台切换也不代表页面退出。

每个适配器都要声明它实际追踪的入口：库 API、原生返回按钮、交互手势、系统返回、模态关闭、宿主直接修改栈。未接入的直接原生修改不能宣称自动支持；若首期不支持外部任意修改，应公开该边界并提供受控集成入口。异步返回确认、返回取消和多层呈现必须分别验证，不能由普通 push/pop 测试推定通过。

## Swift 统一导航执行与封装

UIKit 统一实现、SwiftUI 封装复用是用户已确认的策略。以下 RouteCore、RouteUIKit、RouteSwiftUI 是 [架构](architecture.md) 中拟议模块的简称；依赖划分、宿主包装和工厂形式为技术建议，当前没有对应 target 或可调用实现。

| 层 | 建议职责与依赖 |
| --- | --- |
| RouteCore | 平台无关的目标描述、请求、操作、身份与结果规则；不导入 UIKit/SwiftUI，不保存 UI 控制器或实现导航栈 |
| RouteUIKit | 依赖 RouteCore，统一通过 UINavigationController 和 presenter 执行栈与页面级模态操作，追踪原生返回、交互转场、页面实例和结果等待；不导入 SwiftUI |
| RouteSwiftUI | 依赖 RouteUIKit，通过 UIViewControllerRepresentable 等方式把同一 UIKit 导航实例接入 SwiftUI，提供 Environment/动作入口、状态观察和 SwiftUI 页面工厂；不维护第二套导航执行器 |

同一作用域只有一个 UIKit 导航权威。UIKit 和 SwiftUI 调用进入同一请求处理、guard、提交与结果流，系统返回按钮、交互式返回、模态手势和业务关闭同样由 RouteUIKit 追踪。仍允许多窗口、多 scene 和多个独立导航容器，每个容器各自拥有一个权威实例，不变为进程单例。

RouteSwiftUI 不在同一流程中维护独立 NavigationStack/NavigationPath 或另一份可写页面栈，也不同时以独立 SwiftUI sheet 状态执行 route 拥有的呈现。若需要向 SwiftUI 展示栈或呈现状态，该值是同一 RouteUIKit 实例的观察快照；不能把观察回写再次解释为 push、pop 或 dismiss。

SwiftUI 页面工厂及 UIHostingController 包装放在 RouteSwiftUI 层：工厂把宿主提供的 SwiftUI 页面和必要环境封装为 UIViewController，再交给 RouteUIKit 执行。RouteUIKit 只接收 UIKit 控制器工厂，不依赖 SwiftUI View/UIHostingController；RouteCore 也不为了支持工厂引入 UI 类型。工厂的公开签名和类型擦除方式仍待定。[Apple UIHostingController](https://developer.apple.com/documentation/swiftui/uihostingcontroller)

新建 hosting 边界需要显式传递当前路由实例及宿主所需自定义环境。route 不因此依赖 theme/elements：如页面需要主题，由宿主页面工厂注入。不能假定 SwiftUI 上层的任意自定义 Environment 会自动跨过 UIKit 并出现在新页面中。

representable 的创建、更新、观察与拆卸需要区分自有容器和借用容器。自有容器按声明生命周期创建一次并释放；借用容器仅移除封装自己的观察和桥接引用，不销毁宿主仍使用的实例。body 重算或 update 回调不重复创建导航控制器、不重新 push 初始页面，也不清空当前栈；Coordinator 等技术细节按实际接口选择。[Apple UIViewControllerRepresentable](https://developer.apple.com/documentation/swiftui/uiviewcontrollerrepresentable)

SwiftUI 页面上的库关闭动作应发给同一 RouteUIKit 实例，不同时调用 UIKit dismiss 和另一条 SwiftUI dismiss。外层若由宿主自有 SwiftUI sheet 或其他容器承载，需要明确其关闭责任：向宿主发送一次关闭意图或接收一次外层关闭通知，并同步到本容器生命周期，避免两层重复关闭和重复交付结果。回写 Binding/观察快照应有来源与等值判断，手势取消不能被镜像为已经出栈。

上述桥接按宿主作用域保留稳定身份，状态同步只反映已确认的原生变化。一次原生页面移除只能触发一次结果结算；不得由 UIKit delegate 与 SwiftUI 拆卸通知分别结算。所需 delegate 组合、交互转场完成判断及观察机制仍需实现和验收，不能只凭 wrapper 存在就宣称覆盖完成。

## 三端原生适配建议

| 平台 | 建议适配方式 | 需要保持的边界 |
| --- | --- | --- |
| Swift RouteUIKit | 由宿主注入 UINavigationController/presenter，统一执行页面栈和模态操作，追踪页面实例、交互转场和模态结束 | 每容器一个执行权威，不抢占应用所有窗口，不仅凭 viewDidDisappear 判断出栈；与宿主已有 delegate 的组合策略需实现前确定 |
| Swift RouteSwiftUI | 依赖 RouteUIKit，包装同一导航实例并提供 SwiftUI 页面工厂、Environment 及生命周期桥接 | UIHostingController 工厂留在 SwiftUI 层；不维护独立 NavigationStack/NavigationPath，观察与关闭回写不重复提交或结算 |
| Flutter | 按最终需求选择 Navigator/Router 或 go_router；将原生栈语义映射到本文操作 | 参考库的 go/pushReplacement/replace 名称不直接成为三端契约；不复制私有框架返回手势实现 |
| HarmonyOS | Navigation + 每容器独立 NavPathStack，宿主提供目标构建；选择符合 SDK 的 push/pop/replace/clear 等接口 | NavPathStack 与 Navigation 一一对应；NavBar 根与 NavDestination 有差异，reset 不能未经适配就等同于 clear+push |

鸿蒙的 `NavDestinationMode.DIALOG` 是路由栈内的页面类型，PromptAction/自定义弹窗是另一种呈现机制。应根据首期需要选择适配并记录关闭与返回行为，不保证二者与 UIKit 呈现（含 SwiftUI 封装入口）或 Flutter Dialog 在视觉及手势上完全相同。[Navigation 跳转指南](https://developer.huawei.com/consumer/en/doc/HarmonyOS-Guides/arkts-navigation-jump/)、[弹窗方案选择](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-guides/custom-dialog-select-develop/)

鸿蒙原生 `onPop` 仅在 pop/popToName/popToIndex 显式设置 result 时触发。它不能独自结算无结果返回、系统返回、replace、clear/reset 或其他关闭方式；适配器必须结合自身页面实例记录及可用的原生状态观察完成追踪，不凭 onPop 的存在宣称完整支持。[NavPathStack API](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-basic-components-navigation)

上述 API 的具体可用版本、转场回调和观察机制须在选定 SDK 后核对；目前不承诺已具备某一系统版本上的适配能力。

## 宿主职责、深链与可选能力

宿主负责页面构建、登录与权限策略、认证恢复、错误界面、当前容器选择、导航入口装配和注入对象生命周期。业务参数和权限仍需宿主验证，库中的基础类型诊断不能代替授权。

深链不是首期默认接管的系统能力。宿主负责协议/域名关联、冷启动与热启动接收、重复消费控制、认证恢复、目标窗口选择，以及将链接转换为可执行导航请求。若随后纳入链接解析，应单独规定允许的来源、路径编码、重复 query、fragment 和错误行为；不直接复制参考库域名、固定 `/web` 路径或外链 scheme。

以下暂列可选高级能力，需有实际调用方和独立验收条件后再纳入：

- 多 Tab/Shell 栈协调、分栏联动、多层模态及模态内部导航。
- 异步返回拦截、重定向改写、循环检测、固定/动态别名、动态注册与去重策略。
- 深链构建及解析、外部 opener、WebView 入口、浏览器历史、跨进程导航恢复。
- 代码生成、离线路由清单、模块扫描、自动注册和平台路由声明生成。
- 高级共享元素转场、自定义交互手势、跨容器跳转协调。

参考库可复用的行为观察与需剔除的私有/业务约束统一记录在 [参考审计](reference-audit.md)。参考包许可证均为 Proprietary / All rights reserved，本阶段仅记录需求与行为观察，不复制源代码、资源或业务实现；新库许可仍待定。Swift 已确认统一 UIKit 执行，SwiftUI 为其封装；Flutter 引擎及各端具体适配依赖仍按需求和兼容性决定，不因参考实现或某个 skill 使用特定引擎而提前锁定。

## 后续验收与未定事项

实现后按 [验收](acceptance.md) 分别验证注册/参数、根边界、缺失目标、返回类型、guard 拒绝与取消、并发与迟到回调、释放、多容器隔离，以及三端真实返回/关闭交互。Swift 还须验证 UIKit 与 SwiftUI 入口共用一个执行实例和结果流、页面工厂环境透传、body 重算不重复导航、观察不循环回写、手势取消不出栈、外层关闭不重复 dismiss，以及自有/借用容器的不同释放责任。系统深链、原生手势、窗口关系和鸿蒙 onPop 限制必须通过相应集成路径验收，构建成功不代表行为通过。

当前待定：最低系统和 SDK、Swift 平台范围、Flutter 目标平台与引擎、公开命名、首期模态呈现形式、注册生命周期、宿主直接修改栈的支持方式，以及是否采用本文全部首期建议。本文列出的目录、类型和方法均为拟议，尚未存在可调用实现。
