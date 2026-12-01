# HarmonyOS Theme Catalog

ArkUI 原生 HAP 示例，通过本仓相对路径依赖 `@sxxw/theme` HAR。展示 system/light/dark、品牌覆盖、基础颜色、组件角色、设计基础与原生控件；不实现 elements 或 route。

## 打开与运行

使用 DevEco Studio 打开仓库的 `harmony/` 工作区，准备与工程 API 12 声明兼容的 SDK、Hvigor、OHPM，选择 `catalog` 模块和目标设备运行。示例作为 HAP 消费 HAR，不能将 HAR 独立安装到设备。

从仓库根执行命令行构建：

```sh
cd harmony
node scripts/build-native.mjs har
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
