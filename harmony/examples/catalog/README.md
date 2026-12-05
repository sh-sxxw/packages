# HarmonyOS Theme Catalog

ArkUI 原生 HAP 示例，通过本仓相对路径依赖 `@sxxw/theme` 与 `@sxxw/elements` HAR。入口“Elements 通用控件”打开P0目录，再进入“P1 扩展通用控件”；独立预览提供真实状态、主题、受控接受/拒绝与取消操作。交易组件、Toast/a_toast与route暂不实现。

## 打开与运行

使用 DevEco Studio 打开仓库的 `harmony/` 工作区，准备与工程 API 12 声明兼容的 SDK、Hvigor、OHPM，选择 `catalog` 模块和目标设备运行。示例作为 HAP 消费 HAR，不能将 HAR 独立安装到设备。

从仓库根执行命令行构建：

```sh
cd harmony
node scripts/build-native.mjs har
node scripts/build-native.mjs elements
node scripts/build-native.mjs catalog
```

本机工具可通过 `DEVECO_STUDIO_HOME`、`DEVECO_SDK_HOME`、`HVIGORW_BIN` 和 `OHPM_BIN` 指定。独立 CLI 可设置 `HARMONY_COMMAND_LINE_TOOLS_HOME`，或使用脚本自动发现的 `~/.harmony/command-line-tools-*` 与 `~/.harmony/jdks/`。不要提交本机路径、签名或凭据。缺工具时脚本 exit 2 并报告受阻，不代表原生编译通过。

在本轮模拟器环境中，可在 `harmony/` 目录用 HDC 安装和启动。将 `HDC` 替换为本机 SDK 的可执行文件，先查看设备列表，再将 `TARGET` 设为明确的 Connected 目标；不要省略 `-t`：

```sh
HDC="<SDK根目录>/default/openharmony/toolchains/hdc"
"$HDC" list targets -v
TARGET="<明确选择的Connected目标>"
"$HDC" -t "$TARGET" install examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap
"$HDC" -t "$TARGET" shell aa start -b site.sxxw.themecatalog -a ThemeCatalogAbility
```

启动后输入“中文主题保留123”，依次点击浅色、深色、跟随系统，检查文字与输入保留；在系统“显示和亮度”切换外观，检查 system 模式跟随。原生编译和安装成功不替代这些交互检查。

入口页使用原生 `Column` 作为 `@Entry` 根容器。向 `SxxwThemeScope.content` 传递 builder 时使用 `content: ($$: SxxwThemeContent) => { this.catalog($$); }`，消费 builder 使用 `@Builder private catalog($$: SxxwThemeContent)` 并直接读取 `$$.theme`。嵌套的独立主题同样使用闭包并原样转发上下文；直接传 `this.catalog` 会丢失页面 `this`，先提取 theme 再包装新对象则会丢失主题刷新。完整接入见 [HarmonyOS README](../../README.md)。

## 测试

在 `harmony/` 目录执行：

```sh
node tests/run-core-tests.mjs
node scripts/build-native.mjs local-test
```

第一项仅测试纯逻辑。设备 UI 用例位于 `src/ohosTest/ets/test/`，需在实际 DevEco Instrument Test 环境运行；本轮没有执行 Hypium Local Test 或 Instrument Test。

2026-12-01 已使用独立 CLI 26.0.0.865、SDK API 26 和 ARM64 phone 模拟器完成 HAR/HAP 构建、安装和实际运行。通过 HDC/uitest 检查中文输入“中文主题保留123”、light/dark/system、原生系统外观深色→浅色跟随；三种应用模式切换后输入、焦点和 TextInput 节点身份均保留。截图与像素核对通过，最低/目标 API 12 声明不变；本次不等于 API 12 设备验收。完整接入与边界见 [HarmonyOS README](../../README.md) 和 [验证记录](../../../docs/theme-validation.md)。

## Elements 预览

通过“Elements 通用控件”进入20组P0与追加的玻璃主底栏目录，右上原生菜单切换组件，返回按钮回目录，外观按钮只作用于当前示例主题。预览采用标题/说明、分组预览卡片与下方caption；Button、Switch、Segmented、输入和弹层均提供实际可调交互。“动效”页提供原速、快速反转和中途减少动画；Skeleton组内与独立块均有实际扫光。玻璃页提供可滚动背景、受控接受/拒绝、RTL、活动/减少动画/透明效果与重排。API26系统材质使用 [独立预览](../native-glass-preview/README.md)，默认catalog仍为API12。

骨架示例在切换时保留原内容实例；安全文本只在明确显示时可见，不打印旁路明文。`ElementsMotionProbe`仅为example取证：有界原生FrameNode几何/paint/opacity、原生触摸时间与monotonic采样，不进入SDK。生产SDK没有诊断customProperty。公开API、平台差异与测试入口见 [elements说明](../../packages/elements/README.md)。

## P1 预览

P1页使用本页`@State previewTheme`订阅其已有的`SxxwThemeController`，并在卸载时注销；Scope继续负责原有WithTheme。局部`@Builder`的节点归当前页面管理，不把另一View的`@Prop`代理当作本页状态订阅，也不靠重建key刷新主题。普通inline箭头原样传递已有上下文；真正`@Builder`之间需要引用传参时才由对象字面量触发编译器代理，二者不能混用。

独立P1目录提供Radio、三态Checkbox、Slider、单日日期、日期区间、Popover、Tooltip、Progress、Count/Dot、Input组合十组。所有组保留明暗切换、禁用、减少动画和宿主接受请求开关。日期页可先点“下一次草稿时换肤”，再实际选择一天：只发草稿预览，面板和未提交选择随主题更新；确认后才修改已提交值。“确认后立即重开一次”检查局部session关闭通知中的重入，不把旧轮结果交给新草稿。输入页可切窄宽度，观察两项保持原文本和原生编辑节点，按240/96首选宽度换行。

2026-12-04 对齐版按“允许宿主更新 / 减弱动画 / 启用控件”排列页内控制，程序动作位于卡片外并在预览禁用时仍可用。共同初值为Mixed混合态、Slider3/0…10步长3、日期12月3日/区间3至5日、25%进度、count120/99+、number1234.50和空输入对；日期约束11月1日至次年2月28日，12月10日禁用。日期和区间各有trigger与inline两卡，inline仍使用生产Panel/Draft；Number尾部三点“填入示例”填9876543.2100，输入对在同页另一卡，原草稿换肤/收约束/重开与独立动作放在扩展操作。三项动画按钮以28高视觉、8间距的自适应换行放在对应目标卡紧邻上方；动画首次从Mixed→Unchecked，保留真实擦除与快速反向检查；圆环需要独立帧检查，线形样本不能证明圆环周期。

对齐图库先从新启动的 App 拍共同初值。返回目录保留手动状态。对齐批次的 52 项 Node、HAR/HAP 与原生分组见 [P1 验收记录](../../P1_VALIDATION.md)。26 个目标场景分为沿用的 18 个场景和最终对齐包的 Date/Range 8 个场景，后者包含 6 个唯一 PNG。

首次启动可直接指定P1入口（仅作用于这个example Ability）：

```sh
"$HDC" -t "$TARGET" shell aa force-stop site.sxxw.themecatalog
"$HDC" -t "$TARGET" shell aa start -b site.sxxw.themecatalog -a ThemeCatalogAbility --ps example elements-p1
python3 tests/run-native-p1.py --hdc "$HDC" --target "$TARGET" \
  --hap examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap \
  --artifacts /tmp/sxxw-elements-p1-new
```

从`harmony/`目录执行测试；`--checks`可选实际受影响分组，要求全新产物目录。大跨度离散 Slider、同号极值 Slider 和数字分隔符选区分别使用 `--checks slider-wide-discrete`、`--checks slider-same-sign`、`--checks input-selection`。Date/Range帧先用API12的`UIContext.getFilteredInspectorTree(['id'])`解析当前窗口真实Popup之Scroll ID，再用`getFrameNodeByUniqueId`只采该面板的geometry/opacity/paint；不会把页面根下其它节点变化当作Popup动效。Inspector结构只用于定位，不将整树写入帧记录。模型、HAR/HAP、真实原生交互/呈现帧分别验收，当前状态见 [P1 验收记录](../../P1_VALIDATION.md)。截图或Node中组合区间测试不等于已验证真实中文拼音预编辑、实体键盘或读屏。

2026-12-03历史：P1按CLI26 / API26 ARM64 phone分层验收。模型46/46（Node，非ArkUI）、HAR/HAP构建通过；HAP `595aaa56…11177` 的三项原生检查保护实际分组退格、Slider精确端点和禁用Popover结算/重开/Back。当时84项构建/测试源与冻结副本匹配；这是历史产物范围。2026-12-04的93项生产输入、最终测试层和新HAP见P1验收记录。

此前40项模型、Radio/三态/Slider、日期草稿/确认/取消/关闭重入、数字输入/换肤/分隔符、局部动作、Progress/Badge及键盘避让Popup/Tooltip各有对应批次。五类控件15条normal/reverse/reduce动效采用9+5+1分批实际目标帧，20张十页明暗PNG已逐张查看中文和布局。它们绑定各自历史HAP，未在最终595aaa批次全部重跑。Date/Radio已绑定标准easeOut；旧采样空档失败保留，收尾Date/reduce要求80ms内两次真实帧达到终态并保持稳定。

计时敏感路径在采样结束后才执行uitest dumpLayout；Date/Range发现Scroll后仅采其实际positionWithTransform/size/opacity，不逐帧序列化Inspector属性。发现阶段的Inspector开销不作为精确160/120ms曝光或性能基准。P1页只提供Light/Dark预览；本轮没有新增system模式、真实拼音预编辑/反向选区、物理键盘、读屏、API12运行或平板/2in1验收。窄输入对实测240/96vp和8vp换行间距、同节点/文本保留；这台phone初始卡片也已换行，没有把它当作宽行→窄行断点验证。完整分层SHA和失败边界以[P1 验收记录](../../P1_VALIDATION.md)为准。
