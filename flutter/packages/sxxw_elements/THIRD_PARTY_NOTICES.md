# 标签栏来源与许可记录

## a_elements 标签栏适配

本次按用户在当前任务中明确允许直接复用相关 Flutter 代码的要求，迁移下列组件实现并接入 sxxw_theme；没有整包复制 a_elements，没有引入其私有 hosted 依赖、业务文案或品牌资产。

- 参考位置：`/Users/dbb/Apex/broker/a_packages/a_elements`，仓库快照 `3c256f1dc2d470e3b9d7fe788f2d295528708e25`。
- 上游元数据仓库：`https://github.com/omni-broker/a_packages/tree/main/a_elements`。
- 上游 `LICENSE` 原文：`Proprietary. All rights reserved.`。该标记在适配文件中保留，未改称 MIT。

| 来源文件 | 来源 SHA-256 | 本库适配 |
| --- | --- | --- |
| `lib/src/navigation/tab_bar.dart` | `3fba25deb5f4d49723b1e047dc0d7483c11a7bd17e1d4199f5d5555853d8be0d` | `lib/src/tab_bar.dart`；保留现有 SxxwOption API、release 校验与 theme/字体覆盖；整项下边框/焦点/120ms 视觉和仅横向160ms显露 |

TabBar 的原 SxxwOption 字符串标签继续可用，并使用已有 icon 字段显示宿主图标；未引入 a_theme 的类型。标签保留宿主 family、缩放与当前 labelLarge。显露只改变当前标签条的横向 ScrollPosition，不滚动外层页面；已经可见时保留用户滚动位置。快速更新与减少动画继续按当前平台契约处理。

玻璃底栏及第三方 MIT 依赖的迁移记录位于可选 [sxxw_elements_glass](../sxxw_elements_glass/THIRD_PARTY_NOTICES.md)；core 不依赖该 plugin。

后续包级验收补充：显露由组件内的单个owner协调焦点与选中项；焦点未selected时中途减少动画/TickerMode也显露到当前焦点目标，宿主控制value变化会重新取得选择显露优先权。该修复及回归是本库适配，不冒称参考原文件逐字不变。
