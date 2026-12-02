# elements P0 动画迁移

状态：本轮三端对应动画已迁移，并完成[所列定向验证](elements-validation.md)。此要求补充此前仅立即切换最终态的适配；各平台时序/材质差异和未覆盖范围单独记录。既有 theme/token、最低版本、P0 边界及 UIKit 单一实现策略保持不变。

参考为 `a_elements` 当前快照的实际公开入口与实现；UIKit/ArkUI 按行为复现，Flutter 按用户追加授权复用相关代码并保留来源说明。只覆盖已实现 P0 与另列的[玻璃主底栏](elements-navigation-alignment.md)，MagicCube 品牌加载器、交易、Slider/日期/Popover 等后续项不纳入。参考本身没有独立动画的 Card/Badge 等不添加装饰性动效。

## 对应配方

| 能力 | 参考效果与时间 |
| --- | --- |
| Button / IconButton | Material 默认 200ms linear 状态样式过渡及原生反馈/加载图形，不额外发明弹跳 |
| Checkbox | 选中 240ms / 取消 220ms；勾形延迟 80ms 后 160ms 绘入、120ms 擦除；220ms 缩放峰值 1.18 / .88 |
| Switch | 220ms，Cubic(.34,1.56,.64,1)；md 滑块 18→21→18、sm 12→14→12，颜色状态 120ms |
| Segmented | 220ms 同弹性曲线，单个共享选中块移动与伸缩；文字/背景状态 120ms |
| Input / Search / Secure | 对应边框、清除/附属图形颜色 120ms fastOutSlowIn；不重建编辑对象 |
| TabBar | 120ms 视觉状态、160ms easeOut 滚动定位 |
| Skeleton | 1400ms 线性扫光；完成时 180ms 骨架/内容交接，参考返回 loading 即时隐藏内容；仍保持本库的同内容实例策略，中途反向的适配另按平台说明 |
| Dialog（居中） | `showAConfirmDialog` / `showAInfoDialog` 使用 Material DialogRoute 默认：150ms 入/出、easeOut 淡入淡出，scrim ease |
| Sheet（通用贴底） | 对应显式 `showADialog` / `ADialogPanel`：220ms 进入 Cubic(.32,.72,0,1)，180ms easeIn 退出且下移自身高度 .3，scrim 160/150ms ease |
| ChoiceSheet | 对应 Material BottomSheet：250ms 进入 / 200ms 退出，Cubic(0,0,.2,1) 纵向位移、scrim ease |
| Menu | PopupMenu 默认 300ms 入/出，反向 Interval(0,2/3)，容器前 1/3 淡入，按项数展开宽高、逐项淡入；各端保留原生锚定/键盘职责 |
| Progress | 保留圆形不定进度；减少动画时可见静态等待图形，不显示虚构百分比 |

Material 默认值已核对本机 Flutter 3.47.7 primary SDK；最低 Flutter 3.41 的实现选择另按 API 可用性核实，不使用仅新版提供的便捷 API 来抬高下限。原生平台无法覆写的系统呈现阶段须单独记录，不能把旧的原生默认动画称作参考配方已完整迁移。

## 状态与生命周期

新目标从当前呈现帧重定向，快速切换不能跳回旧起点或由迟到 completion 覆盖新状态。程序改值不产生用户事件；动画不延迟真实受控值提交。选项重排、标签改变、失配/空值和主题更新保持业务 ID 与编辑对象。

减少动画在动画中途开启时立即进入静态终态；离屏、后台、卸载按平台能力停止持续动画。静态形状不创建无用时钟。组内骨架共享时钟，独立块的动画能力与停止条件按平台 API 说明，不把存在窗口等同于所有隐藏状态都能自动检测。Flutter 隐藏且保留子树的宿主使用 `TickerMode(false)`，或 `Visibility(maintainState: true, maintainAnimation: false)`；单独 `Offstage` 不承诺停止时钟。UIKit 维护唯一动效，SwiftUI 仅转发状态/环境，不新增第二份控件动画实现。

ArkUI API 12 的组内骨架通过稳定、只读的 `SxxwSkeletonClock` 订阅共享进度，块卸载时退订；`SxxwSkeletonContent.clock` 为可选扩展，旧的显式 phase/shimmering 输入保留。这样避免多层 BuilderParam 将 primitive 相位冻结为初始值，不使用全局时钟或提高 API 下限。原生扫光验证读取实际 Rect 位移与同帧相位一致性，不依赖 SDK 内部诊断属性。

模态首个完成请求锁定结果，退出结束及内容资源不再被展示使用后再交付等待者；关闭竞争与卸载仍只交付一次。宿主接管关闭请求和异步业务动作的契约保持不变。Harmony 没有呈现宿主的纯 session 模型不需要等待不存在的退场。

## 验证要求

分别检查起始/中间/终态、快速反向、同目标重复赋值、重排/失配、动态减少动画、后台/卸载和关闭资源时序。几何/颜色或实际原生帧应证明有动画过程，不能仅检查存在 Animator/AnimationController。新增验证与原有 P0 结果区分，后续补入 [elements 验证记录](elements-validation.md)。
