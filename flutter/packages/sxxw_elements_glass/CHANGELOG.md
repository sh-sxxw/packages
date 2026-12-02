# Changelog

## 0.1.0 — 未发布

- 按用户指定 ALiquidGlassTabBar 迁移可选玻璃主底栏，保留 classic/standard 配方、宿主选择及重选通知。
- 固定公开依赖 liquid_glass_widgets 1.17.2；iOS plugin 的15.0边界与 core 分离，Flutter/Dart 下限不变。
- 保留来源快照、专有标记与第三方 MIT 许可。包级6项测试和分析通过；catalog普通与navigation测试App通过iOS arm64模拟器构建，iOS26.2新导航/玻璃5组原生定向通过。

- 默认Theme参数与玻璃子树的brightnessResolver一致；拒绝drag回归直接检查指示器目标与选中语义，不只检查外层selectedIndex。
- 原生保持首提交场景，匹配engine frame/raster timing，并校验PNG像素及无额外Flutter绘制；保留两次fixture失败证据，不宣称启动vsync或持续性能验收。
