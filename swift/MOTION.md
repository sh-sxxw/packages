# Swift P0 动画

动画只存在于 UIKit。SwiftUI 包装继续更新同一控件，不创建第二套动画或持有第二份选中状态。下面是对只读 `a_elements` 当前 P0 源码及其 Flutter framework 默认行为的独立实现；不复制私有源码、品牌加载器或业务资源。

| 控件 | 时序与可见行为 | Swift 适配 |
| --- | --- | --- |
| Checkbox | 选中240ms、取消220ms；首次勾形延迟80ms后160ms绘制，取消120ms擦除；220ms缩放峰值选中1.18/取消0.88；状态色120ms | 只缩放16pt视觉方框；触控与焦点区域保持原尺寸 |
| Switch | 220ms spring `cubic(.34,1.56,.64,1)`；45%时thumb宽度达到md21/sm14，再回18/12；状态色120ms `(.4,0,.2,1)` | 自绘thumb与轨道，不缩放原生UISwitch；首挂载保留参考squeeze |
| Segmented | 220ms共享指示块移动与伸缩，同spring；前景/hover120ms `(.4,0,.2,1)` | 一个指示块，布局、选项重排或快速选择从当前矩形重定向；缺失选中项立即收起 |
| Input/Search/Secure | 边框、填色与附属图标120ms `(.4,0,.2,1)` | 保持同一UITextField、marked text、焦点、选区；正常透明描边使用透明颜色参与插值 |
| TabBar | 文字、图标、整项下划线/焦点边框120ms easeOut；选中项超出局部视口时160ms easeOut揭示 | 默认可滚动、显示底部分隔线且无额外项间距；16h/8v内容间距。可见选中项不重置用户位置，拖动打断自动揭示 |
| LiquidGlassTabBar | response/bounce：拖动150ms/.14、释放350ms/.15、按压300ms/.15；250ms/0平滑横向摆动；1.15按压×距离放大 | 连续速度重定向，按压指示器扩张12h/8v；静止未按压不固定放大。系统玻璃/兼容材质共用同一运动实现 |
| Button/IconButton | Material默认200ms linear状态样式过渡 | 颜色、圆角/边框及字号插值；端点保留theme resolver原字体；不增加bounce或按压缩放，触控反馈保持本库原生样式 |
| Skeleton | 1400ms横向透明→高光→透明shimmer；加载完成180ms内容交叉淡入 | 组内块共享一个时钟，独立块挂载窗口时启用本地时钟；继续保留内容实例，加载时隔离编辑/点击/语义；与参考卸载内容的所有权行为有明确区别 |
| Center Dialog | 150ms进/出，easeOut淡入/淡出，scrim ease；不缩放 | UIKit负责原生呈现所有权，内容时钟负责可见阶段；无默认纵向位移 |
| Generic Sheet | 对应显式ADialogPanel：220ms进入 `(.32,.72,0,1)`，180ms easeIn退出并下移自身高度0.3；scrim160/150ms ease | 快速关闭从当前透明度/偏移开始；不叠加UIKit默认转场 |
| ChoiceSheet | Material bottomSheet默认250ms进/200ms出，纵向legacyDecelerate `cubic(0,0,.2,1)`，scrim ease | 同一UIKit面板使用独立recipe，不混用generic Sheet时序 |
| Menu | 默认PopupMenu300ms进/出；反向Interval(0,2/3)，容器前1/3淡入，宽unit=1/(n+1.5)、高unit×n，逐项错开淡入 | 采用库自身UIKit锚定面板，安全区约束、上下翻转、RTL与长列表滚动；Escape/辅助功能退出及背景取消。面板mask、opacity和行阶段由同一时钟驱动，不叠加系统popover转场 |

玻璃底栏表中的毫秒是弹簧response参数；使用连续阻尼方程和当前速度重定向，并在3×response收敛到静态终点，不把response本身当成到时截断的时长。

Card、Badge、Divider、Empty/StateView、AppBar、Overlay/Layers没有新增独立入场、弹跳或循环动画。Progress沿用通用不定进度旋转；没有引入MagicCube品牌资源。

## 中断、生命周期与结果

短动画按单调时间采样，不按帧计数。一个正在活动的元素共用一个CADisplayLink，不为属性分别建立计时器。新目标先采样当前显示值，替换原通道；主题更新与SwiftUI重复赋值不会重新从初始值播放。外部同步只改变呈现，动画不会产生用户事件。

UIKit的 `prefersReducedMotion=true` 或SwiftUI可写的 `sxxwReducedMotion` 环境在动画中途开启时，立即清理时钟并静态显示最终状态；SwiftUI标准的只读 `accessibilityReduceMotion` 系统环境也会转发，二者与UIKit系统偏好按OR合并。不能直接用 `.environment(\.accessibilityReduceMotion,true)` 写入只读key，也不使用下划线私有key。宿主false继承系统/祖先作用域，不强制关闭系统偏好。应用进入后台、控件卸载也结束有限动画并清理重复动画。回到前台时，仅仍挂载窗口且处于loading的骨架恢复循环。普通 `isHidden`、祖先隐藏或滚出滚动视口不等于移出窗口；宿主应同步设置 `animates=false`（Progress用 `isAnimating=false`），不宣称已做通用遮挡/视口检测。窗口/动画回调使用弱引用，释放控件不需要等待动画结束。

弹层的结果在退出可见阶段结束并完成UIKit移除后交付，仍共用一次性结果通道。异步action由宿主决定关闭。取消、hostRemoved与后续关闭竞争不能重复交付；ReduceMotion或后台终止退出动画时也必须完成资源清理与结果交付。

## 验证方法

`MotionBehaviorTests`用可注入时钟采样真实UIKit控件，断言勾形进度/视觉缩放、thumb位置/宽度、共享指示矩形、边框中间颜色、骨架内容与占位的中间透明度及终态。App-host测试覆盖SwiftUI同对象重定向、减少动画，以及Dialog中间帧、退出结束前不交付和结束后只交付一次；截图保留在xcresult。独立时间方程检查不启动设备，也不能替代原生呈现与交互。

实际通过/失败及设备边界由[本轮验证记录](../docs/elements-validation.md)报告；不把模拟器结果当作最低系统或实机帧率验收。

## 玻璃底栏来源

几何和交互配方另核对 Sebastian Degenaar 的 `liquid_glass_widgets 1.17.2`（MIT）；UIKit运动方程和绘制独立实现，许可见[第三方声明](ThirdPartyNotices/liquid_glass_widgets-MIT.txt)。参考选中图文使用正向指示器裁剪与动态缩放，未选图文保持原尺寸并以同形反向裁剪，触控/辅助功能区域不跟随可见裁剪缩小。按下立即预览press/pill，tap up或drag release才提交一次，采用参考已有hybrid分支的时机适配。Flutter standard 的onTapDown约100ms确认后可能已提交起点，再拖动还会提交终点；UIKit为保持一次手势一次请求，不保留该延迟tap计时器。底栏自身的横向pan只在自身触控区域协调本地导航edge/content-pop优先级，避免iOS26内容返回手势抢走拖动，未关闭宿主其他区域的返回。


## P1 配方

P1 使用同一 UIKit motion clock，SwiftUI 仅传递系统/宿主减弱动画与环境。Radio 选中 120ms easeOut；三态沿用 Checkbox 的 240/220ms mark、80+160ms 方框回弹及 checked/mixed 交叉淡化；不改变 P0 Bool 选择。

Slider 位置160ms standard、hover/press状态120ms，thumb hover1.15/drag1.2；拖动直接追随，轨道点击插值，结束回读宿主。当前轨道请求回调中宿主停用/改配置时通过手势 generation 清理旧请求，不追加 end。停用、后台、卸载会取消已有 position/scale 通道并落至宿主静态值。

日历 header/day/trigger 状态120ms；日期面板独立160ms easeOut入场与120ms easeIn退场，alpha0→1、y−4→0、scale.96→1。确认/取消结果在实际移除后一次交付。普通 Popup 与 Tooltip 直接显示/隐藏，不套 P0 Menu 或 Dialog 时序。确定进度160ms standard，非确定进度可见时循环，减少动态效果显示静态提示。Count/Dot Badge 不添加动画。
