# 标签栏来源与许可记录

## a_elements 标签栏适配

本次按用户在当前任务中明确允许直接复用相关 Flutter 代码的要求，迁移下列组件实现并接入 sxxw_theme；没有整包复制 a_elements，没有引入其私有 hosted 依赖、业务文案或品牌资产。

- 参考位置：`/Users/dbb/Apex/broker/a_packages/a_elements`，仓库快照 `3c256f1dc2d470e3b9d7fe788f2d295528708e25`。
- 上游元数据仓库：`https://github.com/omni-broker/a_packages/tree/main/a_elements`。
- 上游 `LICENSE` 原文：`Proprietary. All rights reserved.`。该标记在适配文件中保留，未改称 MIT。

| 来源文件 | 来源 SHA-256 | 本库适配 |
| --- | --- | --- |
| `lib/src/navigation/liquid_glass_tab_bar.dart` | `4d14fd23283cd1799415b68213db5d41d062dd62857f85e947e61f894eacd9cf` | `lib/src/liquid_glass_tab_bar.dart`；Sxxw 前缀、非空语义名称校验，保留 classic/standard 配方 |

顶部标签的独立适配见 [core 来源记录](../sxxw_elements/THIRD_PARTY_NOTICES.md)。当前玻璃扩展以显式 Theme 的 ColorScheme 读取现有 sxxw_theme 映射；没有 Theme 时采用本库默认 SxxwTheme。

## liquid_glass_widgets 1.17.2

- 发布源：[pub.dev 1.17.2](https://pub.dev/packages/liquid_glass_widgets/versions/1.17.2)，仓库：[sdegenaar/liquid_glass_widgets](https://github.com/sdegenaar/liquid_glass_widgets)。
- 发布归档 SHA-256：`bd6c27d70dff598920cb96b03018a044fe75306ee1c23bd0f480a98bac673edd`。
- 作者与许可：`Copyright (c) 2024–2026 Sebastian Degenaar`，MIT；全文保留在 [许可证](third_party/liquid_glass_widgets-1.17.2.LICENSE)。这与上面 a_elements 的专有标记分别记录。
- 发布依赖只有 Flutter SDK。Dart 声明 `>=3.5.0 <4.0.0`，Flutter 声明 `>=3.41.0`，不升级本库原有 Dart/Flutter 下限。
- 实际 iOS plugin 的 podspec 与 Swift Package 声明 iOS 15.0；不能只看 pubspec 的 Flutter 下限而宣称支持更早系统。现有 catalog 目标为 iOS 15.0。

这是第三方 Flutter shader 玻璃效果，不能表述为 UIKit 原生 Liquid Glass。本轮6项包级测试及分析、arm64 iOS模拟器构建和5组原生检查通过，具体批次见[验证记录](../../../docs/elements-validation.md)。像素取证只覆盖首个已提交且光栅化的Flutter场景，不证明启动屏或第一显示vsync无闪；未执行性能benchmark。

适配补充：没有显式Theme时把所选默认Theme实际包进子树，使标准材质参数和第三方brightnessResolver一致；MaterialApp已有Theme时仍沿用宿主Theme，不改变参考配方。
