---
name: packages-theme
description: 在 packages 共享组件库中修改或排查跨端 theme token、三端生成表、主题解析、作用域隔离和偏好恢复。
---

# 定位主题差异

同一 token 在不同平台或宿主显示不同时，从[设计数据](../../../design/tokens/theme.json)中的明暗值开始，依次比对生成表、解析结果、局部覆盖和控件消费值。单个控件用错角色时只改消费点。

## 统一设计数据

- 按[生成规则](../../../tools/tokens/README.md)修改源 JSON。基础色用非预乘 sRGB，RGB 为 0 到 255 的整数，alpha 为 0 到 1 的浮点数。`token@alpha` 会替换透明度。保持标量单位，动效时长用毫秒，`radius.circle` 是比例。
- 仓根执行 `python3 tools/tokens/generate.py`，再执行 `python3 tools/tokens/generate.py --check`。仅排查漂移时直接用 `--check`。检查 Swift、Dart、ArkTS 三份输出与本次变更一致，避免分别格式化生成表。
- 新增或改名时查找公开访问器、默认覆盖、序列化与测试依赖。引入新的参考快照时更新来源和[许可记录](../../../docs/reference-audit.md)。

## 运行时解析与恢复

对照[主题契约](../../../docs/theme.md)检查 [Swift](../../../swift/Sources/SXXWThemeCore)、[ArkTS](../../../harmony/packages/theme/src/main/ets) 和 [Dart](../../../flutter/packages/sxxw_theme/lib/src) 中受影响的实现。

- 品牌色覆盖后检查派生透明色，手动指定的派生值优先。分别验证独立宿主、共享控制器和局部覆盖，切换系统明暗后确认已有控件及输入状态保留。
- 存储变化覆盖连续保存、恢复晚于用户操作、保存失败后继续写入与释放。按[平台入口](../../../SKILLS_SPEC.md)验证对应测试和示例，生成表无漂移只能证明数据同步。
