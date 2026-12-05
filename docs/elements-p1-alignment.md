# Swift 与鸿蒙 P1 对比对齐

日期：2026-12-04。状态：本轮对齐与所列环境验收已完成。基线 `db04e78`，参考 `a_packages@3c256f1dc2d470e3b9d7fe788f2d295528708e25`。本轮只调整 Swift/UIKit、SwiftUI 接入与鸿蒙的 P1 视觉、动效和示例；Flutter、theme/token、交易组件和 route 不纳入，本次未提交推送。

## 共同对比条件

使用同一明暗模式、文字缩放、受控状态与文案，按逻辑单位记录组件几何。Swift 当前为402pt视口，鸿蒙约366vp，不能直接缩放整屏PNG后称逐像素一致。平台导航壳、字体家族和有效触控区域保留系统适配；同一控件的配方与内容结构分别核对。

Inline整体禁用保留平台既有规则：鸿蒙父容器透明度.5，Swift按各子控件的禁用规则处理；具体无效日格与确认按钮的单次.3另有本轮像素检查。

## 视觉基线

| 能力 | 两端共同目标 | 来源或适配边界 |
| --- | --- | --- |
| Radio | 图形16、边1.2、内点8、label12/400、图文gap6、行48且无附加组gap；焦点2pt可见轮廓，状态120ms easeOut | 本库新增配方，沿现有选择控件角色，不冒称参考独立Radio |
| MixedCheckbox | 图形16，暗4/亮2圆角、边1.2；mark采用参考14/16变换，最终笔画1.4；焦点外框圆角暗7/亮5 | 原始path的stroke1.6经过缩放才得到最终1.4；保留240/220ms、80+160/120ms及1.18/.88峰值 |
| Slider | 主体40/含label46，track2、centerY20、横内缩5、thumb14/边2、stop8/边.8；label顶33/字号12；状态120ms、位置160ms | 按真实ASlider角色、停止点边框与hover/pressed装饰；不改抬手事件算法 |
| Date trigger | 高32/h10、字13、尾部calendar图形14/gap6；暗r8/亮r4，亮色focus边2/暗色1，状态120ms | 修正旧文档固定r4的误记；没有参考chevron |
| Date calendar | 宽268/p10、header视觉22、gap8、weekday≥24、gap2、day≥30、六行、无行列gap；翻月图形contentSecondary、星期faint；禁用/跨月透明度直接取.3/.5 | 日格颜色120ms沿本库Swift既有增强，两端保持；参考日历自身的背景、文字和Opacity均直接更新。自然字形/系统缩放可增高；额外草稿key放在示例反馈而非面板内 |
| Date footer | 内容与footer间8，footer有效行48，按钮视觉32/r4/字13 | 本库显式确认/取消增强，参考原始日历没有footer；两端保留草稿与一次交付 |
| Popup / Tooltip | 首选Above，maxWidth280、padding12、margin12、gap4、arrow7，无普通气泡阴影，默认高度按实际viewport约束 | 参考APopup默认Above且无shadow；Date显式Below并保留日期面板阴影，显式maxHeight仍可覆盖；普通Popup没有新增入退场动画 |
| Progress | line4/r2；circle默认24/线2.4；track borderPrimary，fill brandDefault；确定值160ms；圆不定1000ms/.75弧，线不定1400ms/30%片段进入并离开 | 本库新增统一配方；减少动画为静态可见形，保持原有语义 |
| Count / Dot | labelMedium12/400、h4/v1、最低18自然增长、dot8 | 本库新增；cap99、零隐藏及可读名称契约不变 |
| Number / Pair / Action | 继续使用现有Input；Pair240+8+96整项换行，Action图16/视觉24×28与分隔线1×12 | iOS有效编辑行44、鸿蒙视觉40属于既有适配；不重写格式化和退格行为 |

## 同状态示例

沿用本库已经采用的UIKit gallery分支：内容max820、20h/24top，标题24/500、说明13，标题到说明gap8、分区gap24；预览卡r8/边1、24v/20h内容和10v/16h caption。一个场景一张卡，程序动作与状态反馈在卡外，事件反馈放在操作区之后。卡外状态字号13，Popup内容标题12，Progress/Count卡内说明14；P0原有文字样式保持。主要程序更新动作采用tonal，Swift辅助按钮随纵向堆栈铺满，鸿蒙保留自然宽度；这些卡外布局与系统导航保持平台适配，不当作控件内部几何差异。

共同控制顺序为“允许宿主更新 / 减弱动画 / 启用控件”，初始true/false/true。程序动作不随预览控件禁用而失效。明暗都提供明确入口；Swift可保留System作为平台附加项。Mixed、Slider、Date/Range、Progress均提供普通、快速反向、中途减弱的演示入口，紧邻对应目标卡上方；默认字号紧凑横排，窄宽或大字体自然换行/竖排。卸载后不遗留延迟回调。

对比初值：Radio选项一；Mixed为mixed且另示禁用mixed；Slider3、0…10/step3；日期2026-12-03、区间03…05、禁用10日、边界2026-11-01…2027-02-28；Number规范串1234.50、Pair初始空；Progress25%、circle24；Count120显示99+，零值和Dot显隐可单独操作。两端使用相同caption、Tooltip和Popup内容。日期inline与trigger分卡，数字串与输入对分区，不能让一端独有的附加操作改变首个比较场景。

## 验证与交接

两端源码、构建与下表检查已完成；串行使用本任务222/15561采集新图和实际目标动画帧，两端普通示例已保留可操作。历史67/7/1、46/3及旧图库不作为本轮新源码通过证明。字体、触控扩展和系统外壳差异明确列出；最低系统、实体机与完整输入法仍按既有边界记录。鸿蒙总索引`accepted-evidence-index.json`分列13个批次的45条通过记录，包含显式采用的失败批次内通过条目；原失败状态保持。

| 本轮层次 | 当前结果 | 对应证据 |
| --- | --- | --- |
| Swift SDK / Apphost（rev7） | 68/68、21/21通过，零失败或跳过 | `/tmp/sxxw-p1-align-swift-20261204/{sdk-icon-final,apphost-final}.xcresult`；根另读两个summary核对 |
| Swift最低目标 | UIKit、SwiftUI两个elements模块iOS13 emit-module通过 | 同目录`ios13/ledger.json`，25项当前产品源逐字节匹配；复用未变的三个theme依赖产物，不是iOS13运行 |
| Swift最终定向原生（rev7） | 两方法通过，零失败或跳过 | 同目录`native-icon-final.xcresult`；Number/Date/Range两宿主×明暗12页，另含单日草稿/取消/确认四场景 |
| Swift完整图库 / 原生操作（rev6） | 六方法通过；尾图问题按下一段另记 | 同目录`native.xcresult`，44场景、16几何、日期/Mixed/Popup和五类动画操作；末次修正仅影响Number/Date/Range，剩余32页配方未变，不声称rev7重新跑完整44页 |
| Swift普通示例 | 独立构建、安装指纹与运行截图通过 | 同目录`ordinary-final-*`；普通App7文件，测试App另含42份测试Framework/PlugIn，共有debug.dylib也不同，完整manifest分列；根实看Number/Date/Range三张settled图，示例留在SwiftUI Mixed |
| Harmony模型 | 最终52/52通过，零失败或跳过 | `/tmp/sxxw-p1-align-harmony-native-20261204-r1/node-elements-r31-final.log`；原50项及2项生产配置去重测试，含初始化、真实清空、完整禁用集合与标签内容；Node不替代ArkUI渲染 |
| Harmony最终HAR/HAP | r30构建通过 | 同目录`build-products-r30.json`；HAR `d7a874b1…33b380`、HAP `14940a23…26f3b1`，完整双日历页面与原Probe，无临时诊断计数或计时器 |
| Harmony早期图库 / 交互批HAR/HAP | r4c通过，明确保留源范围 | 同目录`build-products-r4c.json`；HAR `f73b54f5…25007ac`、HAP `16672ee7…95f1cc4`；后续日期优化另构建产物，未受影响控件按相同模块源分账 |
| Harmony原图库 | 26场景逐项通过并目视复核，23份唯一PNG | 同目录`gallery-accepted-26.json`；r4c前10张独立合格图与fresh r5续批16张组成，r4c整体失败仍保留。最终Calendar变化后的Date/Range八场景另采，不把原26图写成r30全跑 |
| Harmony最终Date / Range图库 | 8目标场景通过并逐图复核，6份唯一PNG | 同目录`gallery-date-range-r30/`，trigger与inline×明暗，八项整卡/caption均完整；两个暗色视口同时包含两个目标，PNG字节相同，仍按6份独立画面计。其余18场景保留原图库的未变配方范围 |
| Harmony禁用绘制 | Mixed双主题及最终Calendar四项像素通过 | `mixed-selection-range-r3/`的Mixed实现与最终源相同；`inline-pixels-r32/`在最终HAP验证两主题Day/Footer的单次.3合成与实际disabled Button，未降低像素要求 |
| Harmony Slider / 反馈 | 3项通过 | 同目录`slider-feedback-r6/`，拖动生命周期、拒绝更新、端点/键盘与程序静默、反馈保值 |
| Harmony日期 / 区间 | 最终包2项通过 | 同目录`date-range-r32/`，HAP仍为r30；草稿/回调、真实明暗与内部Text身份、禁用日与footer、取消/确认/拒绝/闭后重开、区间重启与Back；原`date-range-r7/`保留历史范围 |
| Harmony内联日期 / 区间 | 最终包2项通过 | 同目录`inline-pixels-r32/`，与四项像素组成完整6项通过批次；真实确认/取消、拒绝后高亮恢复、不完整区间禁确认、两端点恢复；原`inline-r15/`保留历史 |
| Harmony弹层 | 4项通过 | 同目录`popovers-r16/`，真实键盘窗口内12vp安全边距、同编辑器/焦点、动作/Back/重开、Tooltip触控、不可用结算 |
| Harmony Progress / Count | 2项独立记录通过 | 同目录`progress-input-r16/`；整批随后在Input页头定位失败，不能将整批写成通过 |
| Harmony Input / Pair / 原有局部动作 | 2项独立记录通过 | 同目录`input-r19/`；保留键盘弹出时的同编辑器/焦点、真实明暗与格式变化、精确事件数和窄屏换行；整批后续退格seed受此前分隔符切换影响而失败，退格另开会话验证 |
| Harmony连续退格 / 数字图形动作 | 独立会话2项通过 | 同目录`input-independent-r21/`，同编辑器实际两次退格、规范值1345.60/一次事件；图形动作保留焦点/9876543.2100尾零且不增加输入事件，只读/禁用不可执行 |
| Harmony独立等待进度 | 最终无诊断包2项通过 | 同目录`waiting-final-r32/`，circle实测1029.497ms、24/r10/75%弧，line 30%片段进入/离开及裁切、横移；两形减弱后第二实际帧在80ms内稳定，后续持续稳定。line1400ms为源码配方，没有实测周期；`waiting-r24/`保留历史 |
| Harmony五类动画 | 15种组合均有对应通过样本 | `motion-r21/`未受影响的Mixed/Slider/Progress九组，及`motion-date-range-r30/`最终Date/Range六组；r21整批失败仍保留，旧Date两组不代替r30。两类日期减弱后第二实际帧为27/34ms，满足原80ms要求，后续持续稳定 |
| Harmony P0消费者 | 2项通过 | 同目录`p0-consumers-r24/`；原runner未改，Button/Input模块与最终源一致，验证真实中文输入/换肤焦点/清除与静默同步，以及disabled/loading/正常按钮事件 |

Swift本批输入见`source-manifest-final.json`，分列60项构建/测试输入与8份文档；60项输入的规范化清单SHA为`149f1c9b2267d3a6e9f340cc2b54c007085b27c76f0de7ff1b953b092556373a`。`source-manifest-rev7.json`保留测试时的原始冻结清单，文档之后有准确性更新。根复核为`/tmp/sxxw-p1-align-swift-root-audit.json`；构建/测试输入与后续文档更新分开核对。早期SPM窗口绘制夹具失败、Apphost采样与窄屏布局失败分别保留在同证据目录，不覆盖成最终通过记录。

rev6目视发现Number尾部动作过宽、三点图形过薄；真实Apphost确认一端动作226pt挤占编辑器，SF Symbol的alignmentInsets令16高约束变为约1.67高frame。rev7局部固定图形动作hugging并正规化Number与Date尾图的alignmentInsets，不改全局P0 Button；移除图形时恢复原文字动作priority。两宿主修后均为trailing61、button44、image16×16，真实图形ink与Date14×14断言通过。`number-action-ink-before.json`、`number-action-repro`和`number-action-fixed`保留前后证据；不把旧原生操作通过当作当时样式已正确。

鸿蒙r1图库在10/26时因Mixed禁用色二次淡化中止，r2仅显式opacity1仍在严格像素检查中失败，记录均保留。Text原生颜色为contentDisabled `#6F7B89`，白底实际主峰却为`#C5CAD0`；默认禁用10日也从目标.3变为约.12。局部采用API12内容绘制接口保留同一Row/Path或Text、真实enabled/语义与事件守卫，未改P0通用按钮。修后Mixed专用色和Day/Footer的.3合成均已实际验出，完整Radio/Mixed事件断言通过；新版Calendar全链和动画仍分开验证。

r4c图库的长卡定位曾因过大的前置滑动失败，旧11张中只采用先前10张完整组，旧RangeLight排除。夹具改为按实际卡片原bounds细滑，定位时允许使用实际clipped Column，截图阶段仍必须找到精确caption与共同祖先、目标和整卡均未裁切。fresh续采从Range起的六组16场景exit0，未重建相同HAP。逐图复核见`/tmp/sxxw-p1-align-harmony-gallery-review.md`；预览误判的白字缺失已经原PNG像素及独立计数纠正，未算作产品失败，也未据此修改源码。

日期减弱动画的早帧失败另外保留，没有降低80ms标准。官方ace追踪最初发现一次更新创建88个内部Calendar Visual；稳定无状态WrappedBuilder后新建数归零，但仍有整块刷新。随后实际Watch诊断确认，`@Prop`复制等值的constraints和weekLabels会重复写入Observed Draft。最终按min/max、完整禁用日期集合与完整周标签内容去重，真实约束/标签变化继续更新；动画偏好使用独立私有policy，日格透明度直接更新，保留两端120ms颜色增强。最终r30完整双日历、原采样器无额外诊断计时器，Date/Range六动画通过，减弱后第二帧为27/34ms。

WrappedBuilder复用的依据包含[官方Button身份比较实现](https://github.com/openharmony/arkui_ace_engine/blob/36e564869291f147d2675c1098dae483eca47ba5/frameworks/bridge/declarative_frontend/ark_component/src/ArkButton.ts#L125-L149)及[wrapBuilder分配实现](https://github.com/openharmony/arkui_ace_engine/blob/36e564869291f147d2675c1098dae483eca47ba5/frameworks/bridge/declarative_frontend/engine/jsEnumStyle.js#L3770-L3776)，并由本机ace的88→0次新建交叉验证；不把官方分支当作本机运行时逐字相同。原生trace的整数时钟刻度未当作毫秒；上述早帧时间来自实际采样时轴。原失败、诊断包与最终无诊断包分别记录。

鸿蒙r30的93项仓库构建/测试输入冻结在`source-r30.json`。补充清空边界测试后，r32再将原生定位改为有界短手势，保持全高/视口/焦点、原断言与25s超时；`source-r32-final-tests.json`与producer相差两份测试文件，SDK和示例输入逐字节一致。根统一核对见`/tmp/sxxw-p1-align-final-source-audit.json`。普通图库、其它控件的交互、等待进度、P0消费者各用表中相应产物和模块源范围，不冒称最终HAP重跑所有历史场景。

Apphost使用可控clock采样实际UIKit窗口：Mixed/Slider/Progress的中间绘制、反向和reduce、Date/Range面板进退场、独立circle不定三帧及reduce/inactive/resume均分别检查。它证明呈现状态与原生绘制，不能外推墙钟帧率或真机性能。最终21项的原始PNG与manifest保存在同目录`apphost-final-attachments/`；较早批参考图为`apphost-attachments/`，复核说明为`/tmp/sxxw-p1-align-swift-motion-review.md`。根另实看circle三帧与reduce、日期面板和输入对完整换行图。

已知交互问题另行交接：Swift Slider抬手端点、分隔符切换选区和连续退格回调由协调聊天在本轮结束后按其用户授权处理；鸿蒙大负起点网格相邻值及同类分隔符选区问题本轮未修。对齐完成不代表这些行为缺陷已解决。

## 环境边界

Swift实际运行于iOS27模拟器，iOS13只做两个elements模块的API可用性编译；SDK的iOS13、Swift tools5.9/Swift5和example iOS15下限不变。鸿蒙使用API26模拟器与当前工具链，声明的API12下限不变；局部内容绘制接口已核对本地SDK的API12声明，但没有运行API12系统。本轮没有验证旧编译器、实体机、完整系统输入法、屏幕阅读器全流程或墙钟帧率。

平台明细分别见[Swift验收](../swift/P1_VALIDATION.md)和[鸿蒙验收](../harmony/P1_VALIDATION.md)。

## 留供手动操作的预览

| 平台 | 保留设备与页面 | 产物与确认范围 |
| --- | --- | --- |
| SwiftUI | `SXXW Swift P1 Native iOS27 20261203`，`222CF29D…`保持Booted，普通SwiftUI Mixed页 | PID89159；已安装7文件与普通冻结App逐字节一致。根新采原生图确认中文、Mixed/禁用Mixed及动画工具栏正常，SwiftUI宿主选中；DeviceHub打开成功 |
| 鸿蒙 | `SxxwThemeQA20261201`，`127.0.0.1:15561`，fresh浅色Mixed页 | 最终HAP `14940a23…26f3b1`，guest App PID28035；根已查看最终PNG，正常状态恢复、没有活动采样任务；GUI/backend53405与本任务私有调试服务保持运行 |

根交接记录为`/tmp/sxxw-p1-align-final-previews.json`，包含两图SHA及实际确认范围。Swift当前工具链使用DeviceHub，未拼装旧Simulator.app；没有另用桌面自动化核实窗口选择。两台设备留供用户操作，后续自动化应使用其它专用QA；鸿蒙本次调试使用私有18710服务，不重启共享默认HDC或操作其它项目设备。
