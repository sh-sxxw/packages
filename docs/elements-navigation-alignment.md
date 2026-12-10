# 标签栏与玻璃主底栏对齐

本文记录 `ALiquidGlassTabBar` 的三端历史对齐。P0 动画、系统材质差异与当时的验收范围见[验证记录](elements-validation.md)。Swift 当前主底栏采用系统 `UITabBarController`，以下 Swift 玻璃配方对应独立玻璃栏兼容入口。现行接入见 [Swift 原生主底栏](../swift/ELEMENTS.md#原生主底栏)。

## 参考与边界

参考快照为 `a_packages` commit `3c256f1dc2d470e3b9d7fe788f2d295528708e25`：

- `a_elements/lib/src/navigation/tab_bar.dart`、`docs/tab-bar.md` 及对应 example/test。
- `a_elements/lib/src/navigation/liquid_glass_tab_bar.dart`、`docs/liquid-glass-tab-bar.md` 及对应 example/test。
- 玻璃封装运行依赖 `liquid_glass_widgets 1.17.2`，底栏行为另核对该版本发布源码。

Swift 保持 UIKit 唯一实现，SwiftUI 提供 Binding、主题/减少动画环境、尺寸及生命周期封装。鸿蒙采用 ArkUI。Flutter 按用户本次明确授权复用上述相关代码，适配本库 theme；保留来源和版权说明，不继承私有 hosted 地址、业务页面、字体或品牌资源。参考封装是 proprietary；第三方 `liquid_glass_widgets` 为 Sebastian Degenaar 的 MIT 包，二者的许可分别记录。

## TabBar 标签动画

标签文字/图标、整项底边与焦点外框按参考入口核对，状态过渡 120ms easeOut；横向滚动显露为 160ms easeOut，只调整标签条自己的位置。当前项已可见时保留用户滚动位置，重排/文案变化后重新计算位置，快速更新从当前呈现态续接。

视觉主体至少 48，水平/垂直 padding 为 16/8，底边 2；支持滚动与等宽、分隔线、组合标签和宿主语义名。字体继承同一 theme；实际 `a_theme` 源码的 labelLarge 为 14/body weight（标准 400），参考文档称 500 的旧说明不作为修改统一 token 的依据。禁用、失配值、变化/重选、键盘焦点、RTL、大字及运行中减少动画沿用本库受控契约。

ArkUI API 12 的动态组合标签采用全局、只读取 `$$` 上下文的 `@Builder` 模板并直接传递引用。实际原生验证显示，捕获宿主 `this` 的多层转发（包括本轮尝试的 LocalBuilder）会保留初始前景，不能承诺同样的动画刷新；纯上下文模板已用同一 Text/Icon 节点的中间色验证。模板配置保持稳定；示例切换模板时只重建标签条，当前业务值仍由宿主持有。没有为此增加公开订阅服务或每帧重建标签。

## ALiquidGlassTabBar 主底栏

| 项目 | 参考配方 |
| --- | --- |
| 外观 | classic、standard quality |
| 几何 | 栏高 64，水平/垂直留白各 20；extent 104 不含额外宿主安全区 |
| 内容 | 图标 24、标签 11；选中标签 600、未选中 500；未选图文 content.primary、选中 brand.normal，图标和翻译文案由宿主提供 |
| 指示器 | classicIndicator，水平扩展 12、垂直扩展 8 |
| 动态放大 | magnification 1.15，按按压强度和指示器邻近程度作用于图标/标签内容，不是静态选中放大或背景采样倍率 |
| Flutter 玻璃参数 | thickness 30、blur 3、chromaticAberration .3、refractiveIndex 1.59、saturation .7 |
| 光照与颜色 | lightIntensity 暗 .22 / 亮 .3，ambientStrength .12；surface 透明度暗 .06 / 亮 .1；指示器 onSurface .06、交互光 onSurface .04、glowOpacity .2；选中图文取当前品牌色 |

列表不可变且非空，当前下标须有效；点击和重选均报告目标，已提交选择由宿主拥有。拖动时允许短暂呈现状态，宿主拒绝更新后恢复其当前值。对齐按压、拖动跟随、回弹、邻近内容放大和高光生命周期，不创建页面或业务导航。取消、快速重新按压、主题更新、减少动画、后台与卸载不能遗留活动状态。

进一步核对 `liquid_glass_widgets 1.17.2` 的实际底栏、拖动和弹簧源码，采用以下运动配方。response 表示弹簧响应参数，不作为到时截断的动画时长；中断时接续当前位置与速度。

| 运动 | 参考 response / bounce |
| --- | --- |
| 拖动指示器跟随 | 150ms / .14 |
| 放手或选择后归位 | 350ms / .15 |
| 按压强度、厚度反馈 | 300ms / .15 |
| 栏体水平轻移 | 250ms / 0 |

弹簧使用质量 1、刚度 `4π²/response²`、阻尼比 `1-bounce`（本配方 bounce 非负）及阻尼系数 `2ζ√k`。单次拖动位移绝对值大于 4 时，栏体目标为 `clamp(delta × .08, ±.75)`，放手回到 0。放手速度除以轨道宽度大于 .5 或小于 −.5 时，在最近物理项上偏移一项并限制边界，RTL 只进行一次逻辑映射。

内容缩放取决于指示器到每项的距离：在 .52 至 .88 个项距之间做 smoothstep 衰减，将按压强度控制的 1…1.15 放大作用于邻近的选中图文层。未选层只显示在指示器形状外，选中层只显示在其内部，两层采用同一运动形状的反向/正向裁切，避免文字叠显。触摸取消时，已开始的拖动按最近项结束；进入后台或宿主卸载仅清理瞬态，不新增选择事件。参考的 onTapDown 经过 Flutter 点击识别超时，并非原始指针按下事件；平台手势识别时机与底层材质能力的差异需在实际验证结果中说明。

UIKit 兼容入口和 ArkUI 实现采用参考 hybrid 分支已有的提交时机：按下立即预览指示器与按压反馈，抬起或结束拖动时提交一次选择。这样长按后再拖动不会先报告起点重选、再报告终点。Flutter standard 分支仍按上游点击识别回调提交，平台之间不声称逐事件时间点相同。普通触摸取消只结束预览，已经形成拖动的取消按最近项结束，生命周期取消不新增提交。UIKit 兼容入口只在底栏区域协调自身横向手势与宿主导航返回，不全局禁用页面返回。

历史示例提供真实受控主底栏、可滚动背景、明暗切换和重选反馈，使用中性页面文案，不迁移交易页面。自定义栏的安全区和正文避让由宿主组合，分别核对单次留白，避免重复计算。

## 平台与兼容配置

- Swift SDK iOS 13 / tools 5.9 保持。独立玻璃栏自 v0.0.2 起默认使用顶部 20pt、底部 10pt 的留白。iOS 26 起默认使用 Clear Liquid Glass，增强对比度时采用常规玻璃，降低透明度时使用不透明主题底色。旧系统采用兼容材质。现行原生主底栏采用系统材质和平台交互。[Swift 独立玻璃栏接入](../swift/ELEMENTS.md#独立玻璃栏兼容入口)
- Harmony 默认 API 12 HAR/HAP 保持。API 12 实现兼容材质及共同几何/动效；官方[沉浸光感](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-immersive-light-sense-enable/)需要 API 26 且宿主 targetSdk 至少 26，单独运行时判断不足以开启。[独立原生预览](../harmony/examples/native-glass-preview/README.md)使用显式 product 与不同 bundle，默认目标不随之改变；实际能力与降级结果单独记录。
- `liquid_glass_widgets 1.17.2` 的 Dart/Flutter 下限满足本库，但其 iOS plugin 要求 iOS 15。Flutter 玻璃能力放入可选 `sxxw_elements_glass` 扩展包，core `sxxw_elements` 不强制引入该 plugin。现有 catalog 已为 iOS 15，可显式消费扩展；启动前等待玻璃初始化，检查首帧背景，不开启性能监控。

## 历史验收与交付顺序

先验 SwiftUI 真实 Binding、稳定 UIKit 实例、字体、标签动画与玻璃主底栏，再验 ArkUI 原生交互/材质分支；Flutter 源码适配可轻量并行，构建和原生验收放最后。均需检查中间/终态、受控拒绝/重选、拖动取消与快速反向、主题/减少动画、资源释放和当前 example。

旧 P0、参考库 benchmark 和以前的截图均不证明本轮新增底栏已通过。结果补入 [elements 验证记录](elements-validation.md)，原 P0 动画配方见 [动画迁移](elements-motion.md)。不自动提交、推送或发布。
