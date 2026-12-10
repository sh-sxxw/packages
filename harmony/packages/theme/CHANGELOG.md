# Changelog

## 0.1.0 — 未发布

- 增加统一明暗 token、通用语义/组件角色与基础参数消费、精确浮点 alpha、CSS 名查询和品牌透明色派生。
- 增加不可变配置、按外观覆盖与恢复继承、实例 controller、可选持久化、恢复竞态和写入队列处理。
- 增加 API 12 WithTheme/CustomTheme 作用域适配源码、独立 HAR 清单、原生 catalog HAP 和逻辑/原生测试入口。
- 原生构建修复 ArkTS 的抛错类型约束，以及 catalog 的入口根容器和状态字段命名冲突。
- `SxxwThemeScope.content` 改为接收导出的 `SxxwThemeContent { theme: SxxwTheme }`。Scope 通过对象字面量创建响应式 builder 引用；宿主使用词法闭包并原样转发上下文，修复直接传 builder 丢失宿主 `this`、按值传主题导致 UI 停留初始外观的问题。接入写法见 [工作区说明](../../README.md)。
- `SxxwThemeScope` 支持嵌套继承和局部覆盖。子作用域跟随父级主题，合并后的断点校验失败时保留最近一次有效样式，并可通过 `onResolutionError` 观察错误。接入写法见 [主题实现说明](../../../docs/theme-implementation.md#harmonyos)。
- 构建脚本支持独立 CLI 和用户目录中的工具链发现；原生构建、设备交互和 Node 逻辑验证分别记录，见 [工作区说明](../../README.md)。
