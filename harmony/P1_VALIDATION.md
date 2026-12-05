# 鸿蒙 elements P1 验收

## 分组符单字符选区删除

删除只包含一个分组符的选区时，光标按删除方向折叠到分组符相应一侧，展示文本和规范值保持。选区包含数字时由原生编辑器删除相应内容。新增一项模型回归覆盖正向与反向选区、前删与退格、小数点和组合态，该用例在远端基线复现失败。修复后 Elements 60/60、Theme 16/16 通过，HAR 与 catalog HAP 构建成功。

本机证据目录为 `/tmp/sxxw-harmony-standalone.rLDzDPZb/linear-final/`。`source-inputs.json` 固定 93 项输入，清单 SHA-256 为 `3ad9cc08a3bbb861fee9c0208067cf2acd4b923323dbdd268ab208169f5eb031`。HAR SHA-256 为 `09233711b33ed8be84c4212270ff87d6148ec35bcec1994e23bf74c1258b15c5`，HAP SHA-256 为 `23cebb13514e57b56e350eb5f14c8e0835571317d0d38dfb50eb99c6a96ccf2d`。

API 26 模拟器的数字选区和连续退格各通过一项。选区用例验证切换格式后保留同一编辑器与焦点，首次前删保持分组显示和回调计数，下一次前删删除数字并增加一次回调。两项使用同一 HAP。合跑的退格用例继承切换后的格式，初值准备失败，改为全新启动单独复验后通过。见 `native-number/summary.json` 中的选区通过记录和 `native-backspace-fresh/summary.json`。

## 2026-12-05 Slider 同号极值刻度

极值离散网格计算保留乘积和加法各自的舍入残差，最后将刻度舍入至 binary64。仅在分解乘积时按 2 的整数次幂缩放，极小的起点仍能决定中点的舍入方向。 [奇数舍入算法论文](https://guillaume.melquiond.fr/doc/08-tc.pdf)

三项新增模型回归覆盖负同号网格、正同号网格及极小起点打破中点，均在修复前复现失败。修复后 elements 59/59、theme 16/16 通过。CLI 26.0.0.865 / SDK API 26 构建 elements HAR 与 catalog HAP 成功，默认产品声明 API 12。

本机证据位于 `/tmp/sxxw-harmony-slider-ulp.C25dCmEp/`。`final/source-build.json` 是构建与原生验收的快照，`final-model/source-model.json` 只更新了 Node 模型用例。最终 HAR SHA-256 为 `41f3d07b7083d47530fb7a2954440f3d66bd8dc84bb987c74db2e367fc17fe82`，HAP SHA-256 为 `27b1132df273982290e3138e1ae49ad4b5de44a5fa6afdad1ad8ba51668181d0`。

API 26 手机模拟器定向原生验收 4/4。极值用例实际拖到上限后在五个刻度间双向逐格移动，比较八次方向键的完整 binary64 位串，同时核对每键各一次开始、变化和结束且无取消。上限的前一格为 `-1.1235582092889472e308`，位串为 `ffe3ffffffffffff`。常规拖动与受控拒绝、跨零大跨度离散网格、非对称连续上限也通过。详见 `final/native-slider/summary.json` 和 `evidence.json`。专用模拟器和私有 HDC 已关闭，手动预览仍在线。关闭记录见 `/tmp/sxxw-harmony-slider-1ulp.2oWg60/shutdown.json`。

## 2026-12-04 Slider 与数字选区回归

Slider 在大负起点靠近零的离散网格上补偿乘积舍入误差，保留不整除的精确端点。键盘方向键由组件的 pre-IME 处理消费，每键只派发一组开始、变化、结束。数字输入按旧格式分别映射两个选区端点，保留分组符前后两侧。ArkUI 回报已写入的展示文本时，组件保留待执行的选区恢复。

本批构建使用 CLI 26.0.0.865 / SDK API 26，默认产品继续声明 API 12。Node elements 56/56、theme 16/16 通过，无失败或跳过。四条新模型回归先以原实现复现失败，覆盖大跨度网格与短尾、光标两侧、非折叠范围和宿主同步。HAR 与 catalog HAP 构建成功。

证据目录为 `/tmp/sxxw-harmony-p1-behavior.kqvmc7k6/final-v3/`。`source-build.json` 固定 93 项构建与测试输入和当时的 8 份文档，清单 SHA-256 为 `c9cfa3dff5a4b31877ba60e48fe92693472f152d8a602e3351cb7943e38dce96`。HAR SHA-256 为 `d276e87704e08949101d8ae942eeb376c2468a1fa7381f24941c5f3ddcbd3d52`。HAP SHA-256 为 `1daac4e28e56f03dd87705099a729355bf99b30bc9adfbfb12f2fb6188639c67`。

Slider 原生 3/3。离散 `[-1e16, 1]`、步长 `3` 由实拖到上限，随后方向键依次取得 `1 → -1 → -4 → -1 → 1`，各键增加一次开始、变化和结束，取消次数不变。常规拖动、宿主拒绝、程序更新静默和连续 Slider 非对称上限也通过。见 `native-slider/summary.json`。

`input-selection` 在 API 26 ArkUI 使用同一个保持焦点的 `TextInput`，依次验证分组符左侧、右侧，以及只选中分组符的非折叠范围。三次格式切换和两次仅跨越或删除分组符均为零值回调。三次删除有效数字、两次夹具补回数字各触发一次值回调，末态规范串为 `134.50`、事件数为 5。证据见 `native-number-selection/summary.json` 及同目录 JSON、PNG。

同一 HAP 的 `input-backspace,input-action` 通过 2/2。连续两次退格先跨过分组符，再删去数字并重新分组，宿主仅收到一次值回调。尾部动作保持同一编辑器与焦点，保留规范串末尾的零，产生零输入值事件，只读和禁用均阻止动作。见 `native-number-actions/summary.json`。

定向原生验收合计 6/6，产物核对见 `evidence.json`。专用模拟器 `SxxwP1BehaviorQA20261204` 和隔离 HDC 已关闭。命名关闭指令未识别隔离实例，按已核对的专用进程发 `SIGTERM` 后确认验收端口关闭，手动预览仍在线。记录见上级目录的 `shutdown.json`。

隔离诊断包记录到切换前光标在偏移 1，ArkUI 写入新文本后移到 8，随后同文本回报使恢复请求失效。该失败保存在上级目录的 `number-diagnostic/selection.log`。上述通过结果来自最终常规 HAP。

本批曾记录同号区间 `min = -Number.MAX_VALUE`、`max = min / 2`、`step = Number.MAX_VALUE / 8` 的上一格有 1 ULP 偏差，复现见 `slider-rounding-limit.json`，修复见 2026-12-05 批次。原生测试范围为 API 26 手机模拟器，API 12 运行时、实体键盘和真机需另行验收。

## 2026-12-04 Swift / 鸿蒙对齐

本轮对齐 P1 通用控件的布局、颜色、字体、动效及相同初值的 example，复用原 theme。Flutter、theme 源码/token、交易组件和 route 未改。工程 compatible/target 声明保持 API 12；实际构建使用 CLI 26.0.0.865 / SDK API 26，设备为 API 26 ARM64 phone 模拟器。

本轮所列对齐与验收已完成。`accepted-evidence-index.json` 按实际 SDK 输入、HAP 和 runner 分列 13 个批次的 45 条通过记录，包含 15 组动效和最后的普通预览；未将保留的失败整批改写为通过。

### 源码与产物分层

本机证据根为 `/tmp/sxxw-p1-align-harmony-native-20261204-r1/`。

- `source-r30.json` 与 `frozen-inputs-r30/` 固定对齐批次的 93 项构建、配置及测试输入。当时的生产 SDK/example/Probe 与该版本逐字节一致。
- `source-r32-final-tests.json` 固定最终测试层；相对生产快照仅 `elements-p1-models.test.mjs` 增加清空边界断言，以及 `run-native-p1.py` 修正有界小步定位。生产冻结记录未被覆盖。
- 对齐批次 P1 runner 的 SHA-256 为 `94650a2bea8aa227a154d87075fb75016dad739532b2c6607b457cfdf5d4e13b`。该批总索引还逐项核对复用批次所消费的 SDK 文件、example 预览方法和初值。
- HAR SHA-256：`d7a874b11431edd10705408f4caa640aa80dee5f3fa4416163ef181e8733b380`。
- HAP SHA-256：`14940a23a3a6df1d5b22ebfdb4629e640a32def8af76b814b941540b6826f3b1`。
- `elements-r30.har`、`catalog-r30.hap` 是实际冻结产物；构建日志为 `elements-har-r30.log`、`catalog-hap-r30.log`，清单为 `build-products-r30.json`。
- 最终普通 Probe 与先前 r4c 原版同 SHA `ed92de858522ee8546d1357caf5b708fd7d4e5ee92bdd85012e0e94adeacd21d`，已移除诊断字段、计数和额外定时器。

### 已执行的检查

| 范围 | 实际结果与来源 |
| --- | --- |
| Node 生产逻辑 | 52/52，通过且无失败/跳过。保留原 50 项，增加等值约束/星期参数复制、真实改变、初始空和清空回归。见 `node-elements-r31-final.log` |
| HAR / HAP | 两项成功，默认产品声明未升级。HAP 是模拟器安装使用的未签名开发包 |
| 同状态图库 | 逻辑 26 个目标场景、23 个唯一 PNG 字节。未受影响的 18 场景保留旧 `16672ee7…495f1cc4` 批次；最终 HAP 重新采 Date/Range 的 trigger/inline 明暗 8 场景，其中 6 个唯一 PNG。各目标、整卡、caption 的 origBounds 均完整位于实际 Scroll 与应用窗口交集内 |
| 图库目视 | 原 26 与更新的 8 场景均逐原 PNG 复核。见 `/tmp/sxxw-p1-align-harmony-gallery-review.md`、`/tmp/sxxw-p1-align-harmony-date-range-final-review.md`；分账矩阵为 `gallery-accepted-final-26.json`，旧矩阵仍保留 |
| Radio / Mixed | `mixed-selection-range-r3` 的前 4 条通过记录保护真实选择、重选、受控拒绝、动态禁用和明暗 disabled 角色像素。Selection 实现与最终源逐字节同；其中旧 Range 不替代下列最终 Calendar 复验 |
| Slider / 反馈 | `slider-feedback-r6` 的 3 条通过记录保护真实拖动/键盘相邻网格、宿主拒绝/程序静默、非对称连续端点精确值与反馈清理；相关 SDK 源未改变 |
| Progress / Count | `progress-input-r16` 的前 2 条通过记录保护确定/不定切换、减少动画等待可见，及 cap/零值隐藏/显式零值与宿主内容保留。后续 Input 因 `Cannot reveal p1-theme` 使整批失败，失败状态保留；Display 实现和两组 preview 方法与最终源一致 |
| Popup / Tooltip | `popovers-r16` 4/4：真实键盘下同 editor/focus、12vp 安全边距、输入原 bounds 完整、完成/Back/重复打开、触屏提示、禁用程序打开结算和启用重开 |
| 既有 Input / Pair | `input-r19` 的前 2 条通过：键盘仍开时真实换肤与分隔符切换，同 editor/focus/实际颜色；规范值 `1234.509`、输入 1 次、局部动作 0；两个真实输入、240/96/8 窄宽换行和局部动作只读/禁用。该整批后续 setup 失败保留，不能称整批通过 |
| 数字退格 / 新尾部动作 | `input-independent-r21` 2/2：同聚焦 TextInput 两次实际 Backspace，`12,345.60 → 1,345.60`，规范值 `1345.60` 且一次输入事件；ellipsis 填 `9876543.2100` 保留 editor/focus、不增加输入事件，只读/禁用实际点击不改变结果 |
| 15 组动效 | 未受影响的 Mixed/Slider/Progress 9 组来自 `motion-r21` 的前 9 条；最终 HAP 的 Date/Range 六组来自 `motion-date-range-r30`。均读取真实 FrameNode 呈现值，正常/反向/减少动画断言保留；Date/Range 第二个 post-action 真实帧分别为 +27ms / +34ms，且全尾稳定 |
| 独立等待动画 | 最终无诊断 HAP 的 `waiting-final-r32` 2/2：圆环 24/r10、完整 track、75% arc，实测周期约 1029.497ms；线形 30% 段的实际进入/离开/裁切及物理横移，两形在第二个 post-action 真实帧且 80ms 内稳定。线形 1400ms 是源码配方，未计算实际周期或 FPS；r24 另保留历史 |
| P0 消费入口 | 原 `run-native-elements.py` 未改，`p0-consumers-r24` 2/2：真实中文输入、换肤/清除一次/静默宿主同步保持同 editor/focus；按钮 disabled/loading 不触发，正常动作一次 |
| 最终日期 / 区间状态 | `date-range-r32` 2/2：同最终 HAP 通过约束、取消/确认、拒绝/立即重开，实际内部 Text 在选中/换肤中复用且颜色更新；无效日不产生额外事件 |
| 最终 inline | `inline-pixels-r32` 前 2 条：单日/区间确认、取消、同值宿主拒绝后实际高亮恢复，不完整区间禁确认，拒绝后两个提交端点恢复 |
| 最终 disabled 像素 | 同一 `inline-pixels-r32` 后 4 条：Day/Footer 明暗实际专用角色与单次 .3 合成；Day 命中 326/320 像素，Footer 各 308。保留真实 Button.disabled，整批 6/6 |
| 普通手动预览 | `final-preview-r32` 通过：全新启动普通 App，Light/Mixed 初始态、完整卡片及三项动画控制。窗口、服务和 trace 保留运行 |

Mixed 的快速反向证据为实际矩形弹跳/角色呈现变化，未将其写成反向勾形擦除。日格颜色 120ms 是 Swift/鸿蒙共同增强；参考日格与两端外层 disabled/邻月透明度直接更新，未称参考原有该 120ms 效果。

### 日期早帧问题与修复边界

原 `motion-r21` 在 Date reduce 留下真实的 80ms 早帧失败，后续定向与诊断包仍失败，均保留。诊断仅用于定位，不作为最终通过证据。官方 ace/ark trace 证明更新期间新建 88 个内部 Calendar Visual；稳定 WrappedBuilder 后降到零新建，但剩余整块刷新仍使早帧不合格。聚合 watcher 记录进一步证明 V1 `@Prop` 复制等值 constraints/weekLabels 仍触发 external，把相同内容反写 Observed Draft。

最终实现复用同一个 WrappedBuilder、隔离私有动画策略，按 min/max 与规范化的完整 disabled 集合、完整有序星期标签去重，仅真实参数变化写入 Draft；保留实际约束变化与原日期/结果路径。透明外层 Button 不再叠加重复隐式动画，内层 120ms 颜色增强保持。最终六组动画使用移除诊断后的完整 popup + inline 页面，没有隐藏 inline、修改 80ms 或用 timer 采样代替真实帧。

### 本机原生会话与范围

恢复记录位于 `infra-launch-r13.log`。同一专用 HVD `SxxwThemeQA20261201` 冷启动保留数据后，通过本任务隔离 HDC 服务 `127.0.0.1:18710` 和 `private-hdc-tmp/` 恢复连接；本机入口 `hdc-private.sh` 透明传参，目标仍显式为 `127.0.0.1:15561`。这些是本次本机连接信息，不是 SDK 使用要求。默认 HDC server、10060 和 Swift 设备未操作。

交接时 launcher 53401、实际 Emulator GUI/backend 53405、trace holder 53406、私有 HDC server 52661 均 alive，普通 App PID 为 28035。启动、API 26 与稳定连接已有实证；密度由真实 48vp P0 IconButton 校准为 3.5px/vp。最终普通 Light/Mixed 页保留给用户操作，截图/树为 `final-preview-r32/003-final-light-mixed.png` 与同名 JSON，实际 SHA 记录在 `device-handoff-final.json`。交接后不再操作设备，也未关闭 GUI、私有服务或 trace。

API 12 运行时、真机、实体键盘、真实中文拼音预编辑、读屏、系统字号与平板/2in1 未由对齐批次证明。大负起点离散 Slider 网格、数字分隔符切换时选区端点折叠是对齐批次留下的两项问题，后续批次见本页上一节。鸿蒙 inline 整体禁用仍保留父容器 .5，与 Swift 按子控件处理的方式存在平台差异；没有为此改写日期状态机。不据本轮单次时序推断 FPS 或所有设备性能。

## 2026-12-03 历史批次

以下记录仅对应当时源码和产物，不冒作 2026-12-04 对齐版结果。

2026-12-03。elements HAR 与 catalog HAP 使用 DevEco CLI 26.0.0.865 和 SDK API 26 构建。原生交互在 API 26 ARM64 手机模拟器 SxxwThemeQA20261201 上验证。工程继续声明 API 12。

### 当时最终合并源码

| 检查 | 实际结果 |
| --- | --- |
| elements 模型、动效与玻璃数学 | 46/46 通过，使用 Node 24 |
| theme 平台无关逻辑 | 16/16 通过，使用 Node 24 |
| elements HAR 与 catalog HAP | 两项均构建成功。HAP 为供模拟器安装的未签名开发包 |
| 数字输入退格 | 两次 HDC 按键使用同一 TextInput。首次跨过分组符，显示仍为 `12,345.60`。第二次删除前一位数字，显示 `1,345.60`，规范值为 `1345.60`，宿主收到一次值变化 |
| Slider 端点 | 原生拖动请求精确到非对称区间上限 `1` |
| Popover 结算 | 禁用状态下程序打开立即结算。启用后可以打开，按 Back 正常关闭 |

当时 84 项构建与测试输入逐字节匹配验收时的冻结副本。HAR SHA-256 为 `029cb1bfe04ee6344aa46e4effd820052cdc47158641aa08ff59a9ad2eea66dc`。最终 HAP SHA-256 为 `595aaa566775c71c91456b565ba1e992c3d42e99a96c839278b915d24df11177`。验收使用冻结目录中的产物，工作区 build 目录中的旧产物另有对应批次。

本机证据与最终产物位于 `/private/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/`。

- `evidence/harmony-group-delete-sha256.txt`、`evidence/harmony-integrated-final.log` 记录源码与产物指纹。完整构建输入核查见 `/tmp/sxxw-p1-final-harmony-audit.json`。
- `evidence/harmony-elements-har-group-delete.log`、`evidence/harmony-catalog-hap-group-delete.log` 记录最终构建。
- `evidence/harmony-native-group-delete/summary.json` 记录三项原生结果。同目录保留真实布局树与执行记录。
- `packages/harmony/packages/elements/build/default/outputs/default/elements.har` 和 `packages/harmony/examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap` 为验收产物。

### 更早批次与覆盖边界

较早的构建分别验证了日期换肤与草稿、输入对身份与换行、键盘避让、局部动作、进度和角标。五类控件的 15 项动效记录与十页的 20 张明暗截图各自对应历史 HAP。证据索引见 `/tmp/sxxw-p1-harmony-final-evidence-index.json`。

前一次原生退格曾留下未分组文本，证据在 `evidence/harmony-native-review-lean-settled/`。最终修复使用 API 12 删除及 pre-IME 钩子，并在新 HAP 上复验了连续两次退格。

2026-12-03 的设备范围是 API 26 手机模拟器。API 12 运行时、真机、实体键盘、完整中文拼音预编辑和读屏未在本轮验证。专用模拟器已在验收后关闭。
