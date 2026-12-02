# API 26 原生玻璃底栏预览

独立预览 HarmonyOS 的原生 `Tabs` 底部浮动材质，用于与 [默认 elements 示例](../catalog/README.md) 的 API 12 兼容底栏对照。预览由宿主持有当前页与主题，提供中文标签、明暗切换、浮动开关和可滚动背景；不包含业务导航或交易页面。

这是原生系统外壳的能力对照，未把 Flutter shader 的折射/色散参数等同为 ArkUI 可配置参数。通用组件仍在 `@sxxw/elements` 的 `SxxwLiquidGlassTabBar` 中维护，公开契约见 [elements 接入](../../packages/elements/README.md)。

## 配置与构建

默认 product 与 catalog 的 compatible/target 继续为 API 12。只有此模块使用 `glassPreview` product，compatible/target 均为 `26.0.0`，bundle 为 `site.sxxw.elementsglasspreview`，可与默认 catalog 独立安装。

原生材质需要宿主 target 至少 26；仅做运行时 API 判断不足以开启。模块 manifest 已显式启用 `ohos.arkui.UIMaterial.state`，页面使用真实 `Tabs({ barPosition: BarPosition.End })` 与 `barFloatingStyle.systemMaterial`，同时设置 `barOverlap(true)`、`vertical(false)`，满足官方[浮动样式的生效条件](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/ts-container-tabs/)。普通自绘胶囊不因此自动获得系统材质。

从仓库根进入工作区构建：

```sh
cd harmony
node scripts/build-native.mjs glass-preview
```

工具发现和环境配置沿用 [HarmonyOS 工作区说明](../../README.md)。构建入口显式选择本 product，不修改默认目标。生成产物为 `examples/native-glass-preview/build/glassPreview/outputs/default/glassPreview-default-unsigned.hap`。

在本机模拟器中，使用明确的 HDC 目标安装和启动：

```sh
GLASS_HDC="<SDK根目录>/default/openharmony/toolchains/hdc"
"$GLASS_HDC" list targets -v
GLASS_TARGET="<明确选择的Connected目标>"
"$GLASS_HDC" -t "$GLASS_TARGET" install examples/native-glass-preview/build/glassPreview/outputs/default/glassPreview-default-unsigned.hap
"$GLASS_HDC" -t "$GLASS_TARGET" shell aa start -b site.sxxw.elementsglasspreview -a NativeGlassAbility
```

## 检查与边界

检查中文标签和当前页、明暗切换后的背景与正文更新、滚动背景、浮动开关和底部留白。缓存的 TabContent 子页使用同一宿主控制器建立自身 theme scope，并以 LocalBuilder 直接消费主题；纯展示卡片按外观更新，外层页面和 Scroll 身份保留，避免跨 ForEach 的主题快照冻结。控制器由根页面持有并释放，子 scope 只清理自身订阅。

原生系统材质与兼容底栏的几何、动画和光学效果分别记录，不能仅凭 API 26 编译成功宣称视觉或交互通过。当次实际结果见 [elements 验证记录](../../../docs/elements-validation.md)，共同配方见 [导航外观对齐](../../../docs/elements-navigation-alignment.md)。最低系统、实体机与完整无障碍覆盖仍以验证记录为准。

本轮 API 26 模拟器已实际通过浮动/标准外壳、明暗、选中项保留及缓存页换肤检查；图片核对确认标题、卡片与模板图标可读，浮动胶囊和背景材质可见。原始未设置 barOverlap 的普通全宽外壳、缓存页暗色文字冻结及 SVG stroke 未被系统 tint 的失败截图分别保留在验证记录中，没有当成成功结果。
