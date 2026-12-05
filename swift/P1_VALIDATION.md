# Swift P1 验收

## 2026-12-04 Swift 交互回归

本批使用完成对齐后的 60 项构建及测试输入。最终输入 SHA 为 `27c25800a856beaf63f03b139841fec60d5d5fead618a0df106fea32a83754da`，清单为 `/tmp/sxxw-swift-p1-behavior.8GnKZl/source-after.json`。实际工具链为 Xcode 27.1，验收在单独创建的 iOS 27 iPhone 17 模拟器 `92B3B7CF-895B-45B9-AB86-568130D1E791` 串行执行。

Slider 正常抬手按当前轨道取最终值，覆盖两端、拖动中轨道宽度变化和终点回调重入。静止按拇指与缺失抬手触点保留最后请求值。数字输入按旧格式解析两端，再映射到新展示串中的分隔符同侧。测试覆盖分隔符前后、仅选分隔符，以及 SwiftUI 同时改变格式和宿主值。两种宿主通过同一真实 `UITextField` 连续退格，第一次跨过分隔符且零回调，第二次删除数字并恰好回调一次。前删仍由 UIKit 委托与编辑事件模拟。

| 检查 | 实际结果 | 证据目录内路径 |
| --- | --- | --- |
| elements SDK 全量 | 73/73 通过 | `final/sdk.xcresult` |
| P1 Apphost | 21/21 通过 | `final/apphost.xcresult` |
| P1 原生 XCUITest | 7/7 通过，包含 44 个明暗页面场景、数字与日期定向页面及交互 | `final/native.xcresult` |
| iOS 13 目标编译 | 两个 elements 模块和三个 theme 模块通过 | `ios13-final/summary.json` |

证据目录为 `/tmp/sxxw-swift-p1-behavior.8GnKZl`。两批定向失败分别保留在 `sdk-red.xcresult` 和 `sdk-boundary-red.xcresult`。最终三个运行报告均为零失败、零跳过，执行参数与汇总分别保存在 `final/*.argv.txt` 和 `final/verified-summary.json`。iOS 13 仅做编译，本批原生运行范围为 iOS 27 模拟器。独立验收设备已关闭，用户使用的 Swift 预览设备仍为 Booted，见 `shutdown.json`。

## 2026-12-04 Swift / 鸿蒙样式与动画对齐

本轮只调整 P1 的 UIKit 绘制、SwiftUI 适配与两种宿主示例，复用原 theme。SDK iOS13、Swift tools5.9 / Swift5 language mode、example iOS15 下限不变。实际工具链仍为 Xcode27.1 / Swift6.4，实际设备为本任务 iOS27 模拟器 `222CF29D-EC5A-4260-8618-33704F50FFC2`。没有验证旧编译器、iOS13运行、实体机或完整系统候选输入会话。

本机证据根为 `/tmp/sxxw-p1-align-swift-20261204`。最终构建和测试输入按 `source-manifest-rev7.json` 冻结；`source-manifest-final.json` 将60项构建/测试输入与文档SHA分列。纯文档记录在验收后补入，不据此改写已执行测试的适用源码。

| 检查 | 实际结果 | 证据根内路径 |
| --- | --- | --- |
| 最终 elements SDK 全量 | 68/68，零失败、零跳过 | `sdk-icon-final.xcresult`、`sdk-icon-final-summary.json` |
| 最终 P1 Apphost | 21/21，含保留的原12项及本轮9项 | `apphost-final.xcresult`、`apphost-final-summary.json` |
| 最终 iOS13 可用性编译 | UIKit / SwiftUI 两个 elements 模块 exit0；仅编译 | `ios13/ledger.json`，记录命令、依赖模块和25项 elements 源SHA |
| rev6 原生完整批 | 6/6；44图库、16几何、Mixed、Popup键盘/取消/选择、日期两宿主明暗展开与确认、五类示例动画按钮 | `native.xcresult`、`native-summary.json`、`native-attachments/manifest.json` |
| 最终图标修复后定向原生 | 2/2；Number / Date / Range × 两宿主 × 明暗12页，另日期展开/取消/确认4场景 | `native-icon-final.xcresult`、`native-icon-final-summary.json`、`native-icon-final-attachments/manifest.json` |
| 最终普通 App | 独立build、install、launch通过；SwiftUI Number / Date / Range / Mixed稳定画面已查看 | `ordinary-final-build.log`、`ordinary-final-smoke-settled.json`、`ordinary-final-*-settled.png` |

44图库是在 rev6 实际跑完，之后目视检查发现 Number 图标过小和尾部拉宽。真实 Apphost 先复现：SF Symbol 的负 alignment insets 把16高约束对应的 UIImageView frame压成约1.67；UIKit动作被拉到226宽，编辑区只剩47。最终仅对可选图标正规化 alignment insets、给该分支局部横向hugging/compression；恢复文字动作时还原原priority，原编辑器和格式化流程不变。最终两宿主实际 editor229 / trailing61 / action44 / image16×16，像素断言确认三点可读。日期共享SF calendar也正规化为实际14图形，因此最终重跑了上述三类12页。其余32图库场景保留rev6适用范围，不称最终普通App或最终测试App重新全跑44页。

Mixed / Slider / Progress 各有三张不同的实际绘制中间态，验证反向从当前呈现续接、动态减弱后到达终态；Date / Range 有40/80/120ms入口与中途退出记录。Circle另采150/400/700ms、减弱静态、inactive与恢复。上述为可控clock驱动的真实window绘制，不是墙钟帧率或性能测试。rev6独立复核29个相关附件、26个唯一PNG；对称中点和相同静态帧没有重复计作新增状态。记录见 `/tmp/sxxw-p1-align-swift-motion-review.md`；最终21项再次完整执行这些方法，对应图位于 `apphost-final-attachments/`。原生实际点按五类普通/反向/中途减弱入口属于rev6，相关动画和示例实现未在最终图标修复中改变。最终12页、4个日期展开场景及普通稳定画面另经原PNG复核，见 `/tmp/sxxw-p1-align-swift-final-visual-review.md`。

测试App冻结为 `native-icon-final-frozen/ElementsCatalog.app`，49文件清单SHA为 `fac7e0412796cc9f2b302081f0ede9ff30bf0db6b8b3d2a8a29ec65b47ef75f3`。普通App冻结为 `ordinary-final-frozen/ElementsCatalog.app`，7文件清单SHA为 `36dfb970c4d64f661a48a0d00de7fecb7713f85662077e5026c19ca132a7e387`。两者分列：测试App含42个额外测试Framework/PlugIn文件，共有文件中debug dylib不同。普通App仅作同源独立构建与上述稳定画面检查，不继承测试二进制的全部运行结论。

结束时222保持Booted，普通SwiftUI Mixed页前台，最后记录PID89159；`open -b com.apple.dt.Devices`成功。Xcode27使用DeviceHub，未拼装旧Simulator.app；当前设备窗口选择没有另用桌面自动化核实。Swift构建/设备租约已释放，未关闭或重置其它项目设备。

失败证据均保留：初始SPM无应用宿主的drawHierarchy快照不可用，完整像素断言移入真实Apphost后通过；新反向测试原50ms轮询漏过60ms短态，改1ms采样且保留相同终态/卸载断言；窄宽motion行的受压intrinsic阈值已用无约束文字测量修正并实测大字换行；两次局部编译修正及Number红→绿日志均在证据根。首次普通Number的1s冷启动图为空白，未计为smoke，采用3s稳定图。

Slider抬手、分隔符切换选区、连续退格的已协调后续修复仍不属于本轮。相关方法与本轮开始时逐字节核对未变。没有改Flutter、theme/token、交易组件或route，也没有执行提交推送。

## 2026-12-03 及更早批次（历史）

以下记录保留各批当时源码和限制，其中“当前”均指相应历史批次；不替代上表本轮结果。

本轮为 UIKit 单一实现与 SwiftUI 桥接；复用既有 theme，未改变 SDK iOS13、Swift tools5.9/Swift5、example iOS15 下限。只实现通用 P1，交易、route、Toast 和 theme 扩展不纳入。

实际工具链为 Xcode27.1 / Swift6.4。最终审查修复在 iOS27 专用QA `222CF29D-EC5A-4260-8618-33704F50FFC2` 运行；此前 leaf/chrome 图库在 iOS26.2 的 `812D46F1-C136-429E-A320-D032E8A56E4C` 运行。各批次串行，仅操作本任务设备，保留设备数据。Swift 验收结束后关闭了 812，并将 222 交接给 Flutter 普通 App 验收。

## P1 审查修复验收

本批优先收口 Swift。UIKit 持有统一控件实现，SwiftUI 继续复用同一个 UIKit 编辑器和 Slider。修复数字输入的分组符退格与前删位置、输入对的 Binding 回读、Slider 极短尾段和大索引相邻刻度，以及同一单日草稿的重复通知。

| 检查 | 结果 | 本机证据 |
| --- | --- | --- |
| iOS 27 SDK elements | 67/67 通过 | `/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/evidence/swift/sdk-directions-ios27.xcresult` |
| iOS 27 UIKit 与 SwiftUI Apphost | 7/7 通过 | `/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/evidence/swift/apphost-directions-ios27.xcresult` |
| iOS 27 日期 XCUITest | 1/1 通过，点按两种宿主的草稿、取消和确认 | `/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/evidence/swift/ui-date-directions-ios27.xcresult` |
| iOS 13 目标编译 | 两个 elements 模块及三个 theme 依赖模块通过 | `/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/evidence/swift/ios13-emit/summary.json` |

Apphost 使用真实 UITextField 的 deleteBackward 验证两种宿主的退格，并以 UIKit 委托与编辑事件模拟向前删除。覆盖两种分隔符及组合态保留。完整系统输入法和物理键盘未在本批执行。共用的 16 个 Slider 边界在三端模型均通过。iOS 26.2 的两次本批启动尝试在模拟器应用服务处超时。上表的运行结果来自 iOS 27，iOS 13 记录为编译。

本批Apphost7项为原有10项中的5项（受控选择/Slider、单日、区间、marked状态、数字/Pair换肤）及新增分组退格、Pair Binding回读2项；另外5项（leaf绘制、Progress、UIKit Pair、Popup、日期动效）在最终源未重跑，原断言均保留。当前共有12个P1 Apphost方法，不将7项写成全量12项通过。

当前实际测试App位于上述证据根的 `app-build/Build/Products/Debug-iphonesimulator/ElementsCatalog.app`；`source-manifest.json`、`ios13-emit/summary.json` 与根复核 `/tmp/sxxw-p1-final-swift-audit.json` 记录最终源/49项App文件。67/7/1三个xcresult均独立读取为Passed，无失败、跳过或预期失败；`date-attachments/manifest.json`对应两宿主四张亮色日期图，已重新导出核对SHA并查看。

以下leaf/chrome及更早批次均为历史源码记录。最终合并相对chrome已有7项源码变化；旧SDK64/10/16不能代替最终源的67/7/1，也不能将旧普通App作为当前产物。

## example chrome 验收（历史单独批次）

SDK/P0/SwiftUI桥接未变化，只修改 `P1Catalog.swift` 的 `preview`：caption填满宽度后使用backgroundPage，宿主1pt borderPrimary横线，保留24v/20h与10v/16h间距。普通App构建exit0，使用独立QA812实际启动 `--page slider --swiftui`，通过Device Hub点击App内暗色按钮；已查看两张原生截图，亮色caption灰底/横线清楚，暗色按同一主题角色显示分区，轨道、thumb、labels可见且未重叠。QA812随后shutdown exit0。

新普通App与51文件source SHA、7文件App SHA、两图manifest保存在 `/tmp/sxxw-elements-p1-swift-frozen-chrome/`。构建与原生记录分别为 `/tmp/sxxw-elements-p1-chrome-build-ledger.json`、`/tmp/sxxw-elements-p1-chrome-native-ledger.json`。截图为冻结目录 `images/swiftui-slider-light.png`、`images/swiftui-slider-dark.png`。

该目录ledger记录当时相对leaf冻结唯一源码差异为P1Catalog，SDK和测试源逐文件相同，因此当时复用SDK64、Apphost10、native16并单列chrome两图。后续审查合并已改变SDK；这里的“相同”只适用于leaf与chrome两个历史快照，不是与最终合并源比较。此前frozen、frozen-leaf及失败批次保持原状。

## 手绘 leaf 自然尺寸修复（历史，chrome微调前）

根复核原生图库发现 SwiftUI Slider 的track/thumb不可见、labels与caption重叠；同类Progress和Count/Dot也未绘制。UIKit页正常，SwiftUI亮/暗均复现。原因是这三类manual leaf没有内部约束图，默认UIKit fitting未得到自身intrinsic size，drawing bounds为零；UILabel子视图仍可能溢出压住caption。现在SDK提供 `sizeThatFits` 和两种 `systemLayoutSizeFitting`，保留自然尺寸并遵守required轴约束；没有通过example固定加高掩盖。

| 当批检查 | 实际结果 | 证据 |
| --- | --- | --- |
| SDK elements全量 | 64/64、exit0；P0 42 + P1模型12 + P1控件10 | `/tmp/sxxw-elements-p1-leaf-sdk64-retry.log`、同名 `.xcresult` |
| 单批P1 Apphost | 10/10、exit0 | `/tmp/sxxw-elements-p1-leaf-apphost10-final.log`、同名 `.xcresult` |
| 普通App定向原生 | 1个XCUITest方法通过；4页×2宿主×2外观，16场景/16张图 | `/tmp/sxxw-elements-p1-leaf-native16-final.log`、同名 `.xcresult` |
| 当批iOS13可用性编译 | UIKit/SwiftUI两模块emit-module exit0 | `/tmp/sxxw-elements-p1-ios13-leaf/ledger.json`（含完整argv/源码SHA） |
| 当批产物与源码 | 51文件源码manifest、49文件App manifest、逐图名/测试名/SHA映射 | `/tmp/sxxw-elements-p1-swift-frozen-leaf/ledger.json` |

当批普通App副本为 `/tmp/sxxw-elements-p1-swift-frozen-leaf/ElementsCatalog.app`；没有为了冻结再build。总账 `/tmp/sxxw-elements-p1-leaf-current-verification.json` 记录当时每批argv、真实exit、对应testfile SHA与源码运行前后一致性。主App executable未变化，SDK所在的嵌入framework已更新；应核对逐文件manifest，不能仅用主executable SHA判断SDK是否刷新。

新Apphost保护实际示例中的Slider非零高度、track区域绘制像素、5个labels包含于bounds和caption下界；线形/圆形Progress与Count/Dot的实际绘制面积及像素差异。Pair另保护两个inputContainer至少44pt、required-width自然高度、宽→窄→宽选区/身份和caption边界。原生目标只刷新Slider、ValueProgress、CountBadge、InputPair四页的两宿主明暗，不重复未受影响的全部44图；直接断言控件可见frame与caption边界。已查看当前普通App的Slider、Progress、Badge与两宿主Pair截图，图形可见、第二输入完整，caption未压住内容。

当前附件目录为 `/tmp/sxxw-elements-p1-leaf-apphost10-final-attachments`、`/tmp/sxxw-elements-p1-leaf-native16-final-attachments`；各自manifest和冻结目录attachment-map保留对应测试、名字、时间与SHA。

本次保留两条失败记录：冷boot后首个旧P0 Badge测试在SPM无UIApplicationMain runner的UIScreen初始化等待，精确sample见 `/tmp/sxxw-elements-p1-leaf-sdk-sample.txt`，中断批次exit75；Apphost/原生热身后仅一次SDK重试64项通过。首次16场景批次exit65是测试把UITextField的编辑行误当完整inputContainer：真实编辑行22pt，两侧各12pt留白后宽216/72，容器仍44pt高、240/96宽。已分别断言编辑行真实尺寸和Apphost容器尺寸，最后单批10与16场景均通过；未更改SDK来迎合错误夹具。

原native1三类缺图是实际失败证据；没有把未运行过的“旧源码+新像素测试”称为红。旧冻结App `/tmp/sxxw-elements-p1-swift-frozen` 与下面63/9批次为修复前历史，不用于声称当前新源码通过。QA812已shutdown交还设备资源，后续没有再boot。

## 自然尺寸修复前的验证证据（历史）

| 检查 | 实际结果 | 本机产物 |
| --- | --- | --- |
| SDK elements 全量（P0 42 + 独立 P1 模型12 + P1控件9） | 63/63，exit0 | `/tmp/sxxw-elements-p1-sdk-final.log`、同名 `.xcresult` |
| 当前 P1 Apphost | 9/9，exit0 | `/tmp/sxxw-elements-p1-apphost9.log`、同名 `.xcresult` |
| SwiftUI/ UIKit11页明暗图库 | 22次启动、44张截图；图库测试通过 | `/tmp/sxxw-elements-p1-native1.xcresult` 的 `testP1AllElevenPagesBothHostsRenderChineseLightAndDark` |
| 原生三态、日期、Popup交互（SwiftUI先、UIKit后） | 3/3 XCUITest 方法通过 | `/tmp/sxxw-elements-p1-native3.log`、同名 `.xcresult` |
| 当前 UIKit + SwiftUI iOS13可用性编译 | 两个 emit-module exit0 | `/tmp/sxxw-elements-p1-ios13/ledger.json` 与模块日志 |
| 源码/命令对应 | 最终 SDK/example SHA 一致，Apphost9测试文件运行前后相同 | `/tmp/sxxw-elements-p1-swift-final-verification.json`、`/tmp/sxxw-elements-p1-apphost9-ledger.json` |

`native3` 整批退出65：其中附带的人工活跃 IME 测试失败，三个 XCUITest 方法均明确 passed；不把整批称为通过。图库中旧 UIKit InputPair 截图曾发现 caption 裁切，不作为最终布局验收；修复后使用当前 Apphost9 的真实窗口截图 `p1-uikit-pair-complete-wrapped-height` 和几何断言重新验收。

Apphost9覆盖：SwiftUI 接受/拒绝受控请求、原生控件身份、三态120ms中间态与减弱；Slider请求回读；数字分隔符、两端选区和焦点；输入对宽→窄→宽、两个编辑器身份/选区、required-width自然高度、caption下界；单日/区间草稿、同值换肤、约束失效、取消和宿主拒绝；Popup保留内容/最新回调/卸载一次交付；日期160/120ms中间态与减弱退出；Progress80ms中间态、减弱终态与不定静态可见。真实键盘交互验证 Popup 中文输入、关闭重开保留、取消与 typed 完成；日期取消不提交、确认提交；三态按约定循环且拒绝后保留原值。

截图分别导出于 `/tmp/sxxw-elements-p1-apphost9-attachments`、`/tmp/sxxw-elements-p1-native1-attachments`、`/tmp/sxxw-elements-p1-native3-attachments`，各目录 `manifest.json` 保留测试名、设备和时间。已查看组件中文、明暗、日期面板中间态、输入对完整换行和 Popup键盘避让的当前截图。

## 真实失败与修复

- 独立模型初红：默认 step、非有限跨度、极小跨度键盘步进与 .15十进制中点；修复生产规范化/相邻值算法后12项通过。早期 `constraints` 与 UIView同名的编译失败单列，修为 `dateConstraints`，不称为行为初红。
- `/tmp/sxxw-elements-p1-slider-red.log`：小数相邻减值停在原点、轨道tap回调中宿主失效仍追加end、空闲中停用未停止位置通道；各有真实失败，修复后控件9项和全量63项通过。
- 原生 UITextField 不实现可选的 `setSelectionAffinity:`；生产代码按 selector 能力门控。模型保护方向性 base/extent；当前原生验证选区两端与 editor身份，不声称不存在的可选方向setter已通过。
- `/tmp/sxxw-elements-p1-pair-height-red2.log`：requiredW300 fitting给单行高度、第二输入越界、caption压住；增加组件宽度感知 AutoLayout fitting，并移除example无宽度的compressed intrinsic覆写。没有定高掩盖。定向绿后最终Apphost9保护自然高度和宽窄往返。
- 原生首批定位到P1 events标识位于外容器，改在实际 UILabel；三态测试原先错误地把mixed当checked trait，修为可读mixed value与非checked语义，保留明确循环和拒绝断言。

## 输入法与运行边界

人工 `setMarkedText` 激活键盘后，模拟器候选引擎会在任何 locale/theme/wrapper mutation前自行清空标记；键盘就绪后加独立等待基线仍复现，见 `/tmp/sxxw-elements-p1-marked-baseline.log`。这不能作为格式化回归，未改变P0输入器或主题来迎合该场景。

当前通过的 `testP1NumberMarkedStateDefersFormattingAndKeepsLatestLocale` 使用同一真实 UITextField、未激活候选引擎的 marked状态：确认标记期间不格式化、拒绝外部setText、locale/theme刷新不替换，再unmark按旧显示规则解析并按新规则输出。它验证 UITextInput 状态保护，不等于完整中文候选会话已验证。组件/示例正文的Noto中文可读；该模拟器系统键盘候选栏仍可出现系统字体缺字，SDK没有替换系统键盘字体。

未运行 iOS13/15 runtime、真机、硬件键盘或完整 VoiceOver手势验收；iOS13 emit仅证明当前代码API可用性，不代表低版本运行通过。没有重跑旧P0 40页或 theme审计，也没有提交/推送。
