# Changelog

## 0.1.0 — 未发布

- 新增依赖 theme 的 ArkUI P0 通用控件、原生 catalog 独立组件预览与 elements HAR 构建入口。
- 补齐受控值/事件、禁用/loading 隔离、稳定选项 ID、原生输入/显隐、语义名称和局部主题消费。
- 增加一次性 PresentationSession、类型化取消、卸载取消等待者、重入与订阅异常保护。
- 保留内容实例的 SkeletonView 与分组原生动画，不引入业务请求、交易语义、其它P1 控件或 route。
- 不定进度在 reduceMotion 时显示原生静态弧，避免 enableLoading(false) 隐藏指标；安全显隐在帧后恢复既有原生选区。
- 图标为独立原生几何；参考样式与行为重新实现，不打包私有参考源码、字体或品牌资产。
- 迁移 P0 参考动效：Button/IconButton200ms状态样式、紧凑Checkbox勾形与弹跳、Switch spring与挤压、Segmented共享滑块、Input120ms装饰、TabBar标签与选中可见滚动、Skeleton1400ms shimmer及180ms内容交接、各类Modal独立进退场配方与Menu分项渐入。
- 原生animator按UIContext作用域管理，快速反转从呈现态续接，减少动画立即静态，离屏停止、窗口隐藏暂停、卸载取消；API12声明不变。
- PresentationSession在挂载presenter时锁定首个完成结果，退场或卸载后一次性交付；closing重复open复用原Promise，纯模型无presenter仍即时结算。
- Catalog增加原速/快速反转/中途减少动画预览与有界原生geometry/opacity采样；采样不读取输入文本，纯数学测试与原生证据分别记录。
- 新增API12兼容材质的LiquidGlassTabBar：稳定ID受控、双互斥裁切、24图标/11标签、600/500、press/drag解析spring；新增独立API26原生Tabs浮动材质预览product与bundle，default12保持。
- 依据真实V1 primitive冻结证据，共享Skeleton改用组实例内read-only clock订阅；保留独立phase接口，Content.clock可选兼容旧字面量，不暴露SDK诊断属性。
- TabBar直接转发builder引用，修复前景色冻结；仅内容/视口宽度变化重新显露，消除滚动位置反馈反复重启160ms。
- 对齐IconButton primary/20/iconButton圆角；Input清除专用角色、14图形/紧凑28高与独立触控槽；Segmented暗色边框、hover/focus角色与120ms反馈。
