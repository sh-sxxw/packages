# elements P1 验证记录

记录日期为 2026-12-03。三端已实现十组 P1 能力及交互示例，Swift 提供 UIKit 与 SwiftUI 两种接入。最终源码的定向验收和 Flutter 普通示例巡检均通过。范围与配方见 [P1 契约](elements-p1.md)，历史结果见 [P0 验证](elements-validation.md)。

本页统计对应下表平台提交。2026-12-04开始的Swift/鸿蒙视觉与示例对齐另见[对齐记录](elements-p1-alignment.md)；本页旧统计不能替代该轮改动后的新源码验证。

基线为 `00f67a7`，只读参考为 `a_packages@3c256f1dc2d470e3b9d7fe788f2d295528708e25`。既有 theme/token 源码保持不变；Swift SDK iOS13/tools5.9/Swift5、example iOS15，Flutter >=3.41/Dart >=3.11，Harmony API12 声明均未提高。交易、Toast/a_toast、route 与主题专项检查不纳入。

## 平台提交

三笔平台提交均已推送至 `origin/main`。平台记录里的运行、产物和设备状态以各批次时间为准，Git 交付以此表为准。

| 平台 | 完整提交 SHA | 路径数 | 平台验收记录 |
| --- | --- | --- | --- |
| Swift | `15ada26f1a17cfa53e78c0f7e0d1b74fc052d06a` | 24 | [Swift P1](../swift/P1_VALIDATION.md) |
| 鸿蒙 | `2f9e588a3f5215921119aa85bde727458cc177db` | 22 | [Harmony P1](../harmony/P1_VALIDATION.md) |
| Flutter | `46c0f1a20edd9fa73713a55f2fccce24fb5c0336` | 24 | [Flutter P1](../flutter/P1_VALIDATION.md) |

验收清单中的 Swift 51 项、鸿蒙 82 项受 Git 跟踪的输入和 Flutter 147 项，均逐项匹配对应提交中的文件内容。鸿蒙另有 2 项构建生成的 `BuildProfile.ets`，已与验收副本核对。

## 最终合并源码与验证层次

合并保留原有回归断言。修复按当批源码、构建产物和运行记录核对，历史图库与动效证据在各平台小节注明适用范围。

| 平台/层次 | 实际结果 | 证据与适用范围 |
| --- | --- | --- |
| Swift SDK | 67/67 通过 | iOS27，最终合并源；`sdk-directions-ios27.xcresult` |
| Swift Apphost | 7/7 通过 | 两种宿主的实际编辑器退格、前删、组合与受控输入；原10方法保留，本批重跑受影响5项并新增2项，其余5项仅有此前源记录 |
| Swift 日期原生 | 1/1 通过 | iOS27，两宿主实际草稿、取消和确认；4张新图 |
| Swift 最低目标编译 | 五个依赖/产品模块通过 | 当前源 iOS13 emit-module；不是 iOS13 设备运行 |
| Harmony 模型/构建 | 46/46、HAR/HAP 构建通过 | 最终分组删除修复；Node 负责模型，构建负责 ArkTS 编译 |
| Harmony 最终定向原生 | 3/3 通过 | API26，最终 HAP `595aaa56…11177`；分组符两次退格、Slider端点、不可用Popover结算/重新打开/Back关闭 |
| Flutter 分析与测试 | core 116/116、catalog 10/10，两处 analyze 通过 | 当前147项运行源清单 SHA `48de44fe…bd6a`；保留selection4、review9、precision6的原断言 |
| Flutter 最终原生集成 | 5组通过、9张PNG | iOS27，同一合并源；选择、Slider、日期、Popup/Tooltip、输入/展示；普通App另构建与巡检 |
| Flutter 普通 example | 构建、81项产物核对、原生巡检1/1和12张图通过 | `lib/elements_main.dart`，kernel SHA `97f7d08f…ffc3`；与集成测试入口分开 |
| 三端 Slider 边界矩阵 | 各 16/16 通过 | `evidence/slider-live-final.log`，覆盖端点、短尾和高索引网格 |
| 范围与文档 | 检查通过 | UTF8、链接、空白、主题保护、依赖与产品范围；三端运行输入SHA与冻结副本一致 |

Swift 和 Flutter 的最终运行环境为 Xcode27.1 / iOS27；Swift 此前图库及 Flutter 旧批次使用 iOS26.2。Flutter 工具链为3.47.7 / Dart3.13.5；Harmony为 CLI26 / API26 ARM64 phone模拟器。声明下限与实际运行环境分别列于[兼容性](compatibility.md)。

## Swift

UIKit 维护唯一控件实现，SwiftUI 只适配 Binding、环境、尺寸和生命周期。最终修复保护分组符前后退格/前删、输入对受控回读、Slider不等长末段与大索引相邻刻度，以及单日草稿重复通知。Apphost实际调用 UITextField.deleteBackward；前删通过UIKit委托/编辑事件验证，不声称使用了物理键盘。

最终证据根目录为 `/private/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/evidence/swift/`：

- `source-manifest.json`：对应当前源；三个 `*-directions-ios27.xcresult` 与 summary 分别记录67/7/1。
- `ios13-emit/summary.json`：两个elements产品和三个theme依赖的目标编译与源SHA。
- `app-build/Build/Products/Debug-iphonesimulator/ElementsCatalog.app`：本批实际测试App；`date-attachments/manifest.json`对应两宿主的四张日期图。
- 根复核索引：`/tmp/sxxw-p1-final-swift-audit.json`。完整接入及分批记录见 [Swift P1](../swift/P1_VALIDATION.md)。

此前源的64项SDK、10项Apphost、四页×两宿主×明暗16场景，以及caption微调后的两张Slider图分别保留在 `/tmp/sxxw-elements-p1-swift-frozen-leaf/` 和 `/tmp/sxxw-elements-p1-swift-frozen-chrome/`。它们保护当时的自然尺寸、绘制和预览分区；后续合并修改了SDK，不能将旧冻结App称作最终合并产物。

真实修复包括 UIKit Pair 的宽度感知自然高度，以及 SwiftUI Slider/Progress/Count 的手绘leaf fitting。旧44页图库测试方法通过后，看图发现零高度绘制与caption重叠，故未标为44页视觉全部合格；修复在SDK尺寸入口完成，未以example定高掩盖。冷SPM初始化中断、误把编辑行当容器的夹具失败与人工活跃IME失败均保留原记录。

## Harmony

最终HAP SHA为 `595aaa566775c71c91456b565ba1e992c3d42e99a96c839278b915d24df11177`。以下证据路径相对 `/private/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/`：原生报告为 `evidence/harmony-native-group-delete/summary.json`，SHA清单为 `evidence/harmony-group-delete-sha256.txt` 和 `evidence/harmony-integrated-final.log`；HAR/HAP日志为 `evidence/harmony-elements-har-group-delete.log`、`evidence/harmony-catalog-hap-group-delete.log`。根复核索引为 `/tmp/sxxw-p1-final-harmony-audit.json`。

最终产物在上述 `sxxw-p1-fix-qhhu2s_r/packages/harmony/` 下：`examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap` 与 `packages/elements/build/default/outputs/default/elements.har`（HAR SHA `029cb1bf…66dc`）。当前84项构建/测试源与该副本一致；主工作区build目录的两个旧产物不能作为最终包使用。

鸿蒙独立接入、构建命令与验证汇总见[Harmony P1验证](../harmony/P1_VALIDATION.md)。

最新原生两次Backspace作用于同一TextInput：首次仅跨分组符、不发值事件；第二次显示 `1,345.60`，规范串 `1345.60`，宿主仅一次输入事件。此前首次退格显示未分组文本的真实失败保留在 `evidence/harmony-native-review-lean-settled/`。修复使用API12删除及pre-IME钩子，未改变Slider既有ULP算法。

原生其他能力采用分层记录：

- `/tmp/sxxw-p1-harmony-native-13/summary.json` 的7条核心记录：数字输入/换肤/分隔符、输入对身份、局部动作、进度/角标、键盘避让Popover/Tooltip。Popup实际输入框完整落在面板内，底部安全间距12vp，同一编辑器与焦点保留。
- 日期严格换肤链 `/tmp/sxxw-p1-harmony-theme-debug18/summary.json`：实际面板/触发器/文字颜色、同节点草稿、取消确认、宿主拒绝、同步重开和约束失效。临时日志移除后的生产HAP又做了短链复验。
- 五类控件15条normal/reverse/reduce动效按9+5+1分批采实际目标帧；20张十页明暗PNG位于 `native-16`。它们对应各自HAP和源码，不声称最终595aaa批次重跑全部图库/动效。
- `/tmp/sxxw-p1-harmony-final-evidence-index.json`、`/tmp/sxxw-p1-harmony-final-source-manifest.json` 与图库复核文件记录上述历史层次；旧source manifest不能作为当前最终源匹配证明。

真实修复包括Radio伪重选、Builder失去this、Popup原生输入右侧裁切及键盘平移后箭头失指向。日期换肤曾只有page变暗而panel仍亮；P1宿主页改为持有同一controller的主题State并按生命周期退订，P0 Card还原、theme/token未改。旧动效取证236/120ms空档未计通过；后续减少动画在80ms内两次实际目标帧达到终态并保持。Inspector发现开销不充当160/120ms性能基准。

## Flutter

P1按用户授权复用相关a_elements代码，保留固定快照、来源SHA与 `Proprietary. All rights reserved.` 原声明，详见[来源通知](../flutter/packages/sxxw_elements/THIRD_PARTY_NOTICES.md)；没有将其改称MIT。既有可选glass扩展的第三方MIT依赖另有[通知](../flutter/packages/sxxw_elements_glass/THIRD_PARTY_NOTICES.md)，不改变P1参考代码或本库整体的许可状态。最终合并源147项均与验收副本一致，原selection4、review9和precision6断言保留。清单、阶段命令与退出码位于 `/tmp/sxxw-p1-flutter-final/`；根独立重算147源和81项普通App内容均无差异，记录在 `root-independent-current-audit.json`。

Flutter独立接入、执行命令与验收页见[Flutter P1验证](../flutter/P1_VALIDATION.md)，本机总索引为 `final-index.json`，SHA `d5870c3243011f9a807ed698885d97fb5e59898736d7815e75598be4280cef6b`。

当前全包输出 `flutter-merged-full-root.log` 与鸿蒙构建日志存放在同一 `evidence/` 目录，记录 `+116: All tests passed!`。core 与 catalog 分析、catalog 10 项测试的日志见本机总索引。最终原生报告 `peer-merged-native/native-report.json` 记录五组覆盖：

- Radio选择/重选、三态循环、拒绝/禁用及换肤；Slider的start/change/end/cancel、拒绝、端点与短尾步进。
- 严格纯日期、禁止范围内部跨禁用日、草稿/取消/确认；Popup一次结果、可编辑内容、Tooltip触屏和Escape。
- 数字串正向(2,6)/反向(6,2)即时选区、换肤后同一EditableText与focus；分组符首次退格不回调、第二次规范串1345.50且一次回调；Pair中文、进度和99+角标。

原生测试没有新增requestFocus来绕过旧断言。旧v2同一focus断言失败保留为历史，最终合并版iOS27通过；没有把缺乏证据的环境归因写成结论。第一次drive虽exit0却未启动业务测试，记录为启动失败，不能算原生通过。review9、precision6和selection4均保留实际红绿证据。

普通App为 `ordinary-v3/Runner.app`，入口为 `lib/elements_main.dart`；集成测试App入口另列。安装后的全81项路径/类型/大小/内容/链接与kernel已核对；系统规范化的权限mode差异单列，不声称mode清单完全相同。

普通example的 `ordinary-visual/Visual27-attempt3.xcresult` 独立读取为1/1 Passed，无失败、跳过或预期失败，进程exit0。目录、Slider、日期草稿、Popup和数字输入各有明暗图，另加区间日期间距两图，共12张，`verified/images-manifest.json`逐张SHA无差异。实际区间触发器末日与chevron有间距；Popup可交互内容、中文和输入对布局清楚。最初临时XCTest误点合并语义卡，另一次目录首次导航未打开Slider；只修`/tmp`夹具的精确定位与有界重找，保留失败日志与差异，原业务断言及live源码未改，不将导航失败推断为组件缺陷。

12图均已查看：Slider到10、普通inline日期草稿与确认、Popup列表/网格、数字分隔符与局部动作、Pair中文保留。普通日期图验证inline，锚定弹层由前述五组集成中的日期组覆盖；range间距结论仅适用于本次402pt设备。

## 未验证范围与设备

未运行真机、iOS13/15 runtime、Harmony API12 runtime、Flutter最低工具链/Android原生、物理键盘与完整VoiceOver/读屏矩阵。SDK最低目标编译、模型和新系统模拟器结果分别表述，不能互相替代。

Swift人工setMarkedText在活跃候选引擎下会于SDK更新前自行清空，保留独立基线；无活跃引擎的真实UITextField marked状态保护通过。Harmony完整中文拼音预编辑与原生反向选区、Flutter真人IME候选会话未验收。App内Noto中文可读不代表系统键盘候选栏字体已修复。UIKit原生不支持可选selectionAffinity setter，模型方向与原生端点/身份分别验证。

Harmony本轮仅phone，Pair两种卡片宽度均已换行，不能称原生row→wrap断点通过；浮动键盘、窗口调整、平板/2in1未验。P1鸿蒙示例只提供Light/Dark，未新增System矩阵。

本轮只操作已确认属于packages的专用设备；Swift812/F52、FlutterA341、交接的iOS27设备222及鸿蒙15561均已停止。222停止记录为 `ordinary-v3/shutdown-27-ledger.json`；根另独立读取simctl inventory，四个packages设备均为Shutdown。保留Swift App及设备数据，没有接管HDC10060或其他项目设备。
