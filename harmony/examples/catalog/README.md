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

本机工具可通过 `DEVECO_STUDIO_HOME`、`DEVECO_SDK_HOME`、`HVIGORW_BIN` 和 `OHPM_BIN` 指定；不要提交本机路径、签名或凭据。缺工具时脚本 exit 2 并报告受阻，不代表原生编译通过。

## 测试

在 `harmony/` 目录执行：

```sh
node tests/run-core-tests.mjs
node scripts/build-native.mjs local-test
```

第一项仅测试纯逻辑。设备 UI 用例位于 `src/ohosTest/ets/test/`，需在实际 DevEco Instrument Test 环境运行。本次交付环境缺少鸿蒙工具链，HAR/HAP、Hypium 和设备交互尚未验证；完整接入与边界见 [HarmonyOS README](../../README.md) 和 [验证记录](../../../docs/theme-validation.md)。
