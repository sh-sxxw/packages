# HarmonyOS Theme Catalog

ArkUI 原生 HAP 示例，通过本仓相对路径依赖 `@sxxw/theme` 与 `@sxxw/elements` HAR。Theme 目录保留现有功能；入口“Elements 通用控件”打开 P0 组件目录与独立预览，展示可操作的状态、主题和取消行为。交易组件、其它P1 与 route 暂不实现。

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
