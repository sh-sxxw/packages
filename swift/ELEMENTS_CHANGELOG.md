# Swift elements changelog

## 0.1.0 — 未发布

- 增加 P0 通用控件的 UIKit 单一实现，复用既有 theme、字体解析与设计 token。
- 增加 SwiftUI 的同对象封装、受控 Binding、环境映射、输入保护和 UIKit 呈现结果适配。
- 增加独立 ElementsCatalog，UIKit 与 SwiftUI 宿主共用控件，目录/分组预览/状态调节参考 a_elements example。
- 增加用户事件、输入/显隐、配置覆盖、骨架保留、呈现一次性、桥接生命周期和原生示例测试。
- 迁移P0控件各自的参考动效、共享shimmer及内容过渡；三种modal区分时序，支持快速重定向和减少动态效果，SwiftUI复用UIKit。
- 补齐 TabBar 标签/图标与整项下划线动画、滚动揭示和分隔线；新增用户指定的玻璃主底栏及同一 UIKit 的 SwiftUI 封装、受控拒绝回弹与材质回退。
- 菜单改用库自身 UIKit 锚定面板，保留分阶段动效并修复原生触控、重复触发和退出结果所有权。
- 对齐 Input 双侧留白/clear 聚焦条件、IconButton 主前景、Segmented outline/hover 和 Card 默认无边框；样式继续消费已有 token。
- 没有增加其余 P1、交易或 route 产品；没有打包 SDK 字体或改变 theme 默认行为。
