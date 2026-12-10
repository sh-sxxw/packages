# Changelog

## 0.1.0 — 未发布

- 新增原生主标签容器 `SxxwMainTabs` 和导航标题模式适配。宿主持有选中 ID 和导航栈，页面按稳定 ID 保留状态。
- 独立玻璃栏标准高为 88vp，支持备用选中图标和可见转场后通知宿主。释放位置取最终触点，停顿超过 40ms 后按最近项结束。
- 对齐 UIKit 的 Button 按压和悬停背景色，四种样式沿用现有主题角色和前景色。
- 修复 Slider 拖动期间键盘抢占，以及同步停用时旧预览覆盖宿主值的问题，保留键盘相邻刻度与独立取消事件。

- Calendar跨modifier复用稳定WrappedBuilder，保持内部Text身份；动画策略独立观察，等值constraints/weekLabels复制不反写Draft，真实内容变化仍更新。最终Date/Range六组真实动效通过，其中两组reduce保留原80ms早帧断言。透明外层使用静态opacity，内部120ms颜色是两端共同增强。

- 对齐Swift与参考P1的Radio/三态紧凑布局与焦点、Slider标签/停止点/暗色halo、Date触发器与无间距日历、Progress24/2.4及不定配方、Count12与Dot8；不改Slider网格算法与数字格式化。
- Date/Range增加默认关闭的 `inline` 展示模式，复用同一生产Panel/Draft；Number增加默认空的尾部局部动作并复用现有输入路径。Popup默认Above且无额外阴影，高度由可用视口约束，保留显式方向/最大高度、键盘避让和结果清理。
- P1 catalog统一初值、中文标题/说明、控件顺序、分卡、卡外程序动作和反馈，保留草稿换肤/收约束/立即重开等扩展操作。保留内联草稿与生产hook四项轻量用例，新增两项参数等值复制、真实改变与清空回归，当前52/52；本轮构建、图库与原生结果按来源分账，见平台P1验收记录。

- 修复分组数字的原生退格：首次跨展示分隔符，第二次删除数字且只回调一次；组合态保留。修复Slider端点、短尾段和密集网格的相邻刻度；不可用Popover结算程序打开请求。最终模型46项及API26三个原生定向场景通过，历史图库/动效按各自源码单列。
- 新增P1通用控件：RadioGroup、三态Checkbox、单值Slider、纯日期/区间、锚定Popover/Tooltip、线形/确定Progress、Count/Dot Badge和数字串/输入对/局部动作，保持P0接口与API12声明。
- 复用现有theme角色；日期268面板160/120ms、三态真实裁短勾线和横线、Slider/Progress160ms，普通Popup/Tooltip直接显隐，不套用Menu动画。
- 日期独立草稿/确认/取消，禁用集合与边界、较早/跨禁用日重设起点、不可变草稿观察、外部值同步与每轮确认快照，保护同步关闭重开结果。
- Slider网格包含max、等距向大、末段键盘相邻调整，有限极小step保护；手势请求/宿主值与cancel/end分离。
- 数字串保持输入法预编辑，提交按source分隔符解析后按最新格式呈现并映射双端选区；输入对保持原生节点整项换行。P0 Input新增可选元数据/焦点hook，不改原值回调契约。
- Catalog增加十类P1独立可交互页、草稿时换肤、受控拒绝与关闭立即重开，新增模型和真实HDC/FrameNode取证入口；具体通过范围见P1验证记录。
- 新增依赖 theme 的 ArkUI P0 通用控件、原生 catalog 独立组件预览与 elements HAR 构建入口。
- 补齐受控值/事件、禁用/loading 隔离、稳定选项 ID、原生输入/显隐、语义名称和局部主题消费。
- 增加一次性 PresentationSession、类型化取消、卸载取消等待者、重入与订阅异常保护。
- 保留内容实例的 SkeletonView 与分组原生动画，不引入业务请求、交易语义或 route。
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
