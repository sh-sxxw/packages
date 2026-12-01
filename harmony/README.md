# HarmonyOS theme

`packages/theme` 是独立 HAR；`examples/catalog` 是仅依赖该 HAR 的原生 ArkUI 示例 HAP。本轮没有 elements 或 route 工程。生成的 `TokenData.ets` 来自仓库统一 token 文件，请使用仓库生成器更新，不手改。

示例文件与启动步骤见 [catalog README](examples/catalog/README.md)。

当前能力包括 66 个基础色、112 个组件角色、27 个通用语义角色、133 个排版/间距/圆角/断点/层级/动效标量；与统一数据保持相同的明暗值和表达式。`SxxwTheme.cssName` 可以取得基础色对应的 CSS 名称。语义角色提供数据引用，不引入账户或交易行为。

## 接入

在消费模块的 `oh-package.json5` 中加入本地依赖 `"@sxxw/theme": "file:<theme模块相对路径>"`，通过 `@sxxw/theme` 导入。工作区 catalog 展示了完整接入，不需要注册全局实例。

1. 宿主创建并持有 `SxxwThemeController`，将它交给 `SxxwThemeScope` 的 `controller` 参数；在 `content` builder 中显式接收当前 `SxxwTheme`。
2. 通过 `setMode` 在 system/light/dark 间切换。Scope 使用所属 UIAbility 的当前配置、环境事件和主题生命周期刷新系统模式；宿主自定义非 UIAbility 环境时应通过 `setSystemAppearance` 提供当前外观。
3. `SxxwThemeOverrides` 和 `SxxwThemeConfig` 采用只读字段及私有复制 Map；`withColor`、`withComponentColor`、`withSemanticColor`、`withScalar` 返回新配置。未指定外观的颜色覆盖作用于明暗两种模式；指定外观则仅影响该模式。
4. 单项 `without...` 恢复继承；`resetColors` 保留标量，`resetScalars` 保留颜色，controller 的 `reset` 恢复构造时的初始配置。
5. 一个 Scope 生命周期内保持 controller 身份稳定。Scope 释放自己的环境监听和订阅，不销毁注入实例；宿主在其他消费者结束后调用 `dispose`，可重复释放。

颜色通过 `SxxwColor.toRGBA()` 转为 ArkUI `ResourceColor` 可消费的 rgba 字符串，alpha 不提前量化为 8bit。共享 `#RRGGBBAA` 先解析为通道，不能直接交给使用 AARRGGBB 的平台字符串解析。覆盖 brandDefault 后重新解析两个透明品牌派生色及引用它的角色；显式派生色/角色覆盖优先。Dim/Ink 等其他基线颜色不自动派生。

`SxxwNativeTheme` 将当前解析结果映射为原生 `CustomTheme.colors`，彩色背景文字使用 `contentInverse`。API 12 没有 API 20 的 `darkColors` 属性，因此 Scope 在配置或实际外观变化时替换当前颜色对象，并使用 `WithTheme.colorMode`；相同配置和外观不会重复写入状态。系统外观读取宿主 UIAbility 配置，局部强制明暗不覆盖底层系统外观；库不调用应用级 ThemeControl 或 setColorMode。原生语义映射不等于已经实现 112 个自定义控件的样式。

## 基础参数与单位

`scalar(key)` 返回统一标量。文字使用 fp，布局使用 vp；`SxxwTypography` 提供大小、平台最近 100 档字重和独立行高比例。`font.size.sN`、body/heading 字重、tight/relaxed 行高覆盖传播到对应排版角色，角色显式覆盖优先。catalog 的应用配置启用了系统文字缩放；库不把字号变为固定 vp，也不重复乘系统字体倍率。

所有标量须有限。字体、排版、control 尺寸及断点须大于 0；字重为 100…900；circle 为 0…0.5；Bezier x 坐标为 0…1，y 坐标允许有限负值/过冲；其余非负。合并后断点须 mobile < tablet < desktop，分类上限包含边界。圆形半径按实际短边乘 circle 比例计算，不把 0.5 当作绝对 vp。

层级是所在容器内的语义顺序，不能跨窗口排序。`SxxwMotionCurve` 保留四个控制点；时长标量以毫秒计。执行动效的宿主需处理系统减少动态效果，本 theme 包不启动动画。

## 可选存储

不传 storage 时完全内存使用；宿主实现 `SxxwThemeStorage.load/save`，自行选择存储位置、权限及编码介质。版本 1 JSON 由 `encodeSxxwTheme`/`decodeSxxwTheme` 提供，保存 mode、standard preset 和显式覆盖，RGBA alpha 保留浮点值；不承诺与其他平台存储格式相同。

`setConfig` 同步更新内存，将不可变快照按接受顺序入队，再通知观察者；观察者重入修改也保持 FIFO。一次保存失败不回滚 UI、不阻断后续写入，通过 storageError 和可选错误回调报告；`flush()` 等待调用前接受的队列并在最新保存错误尚未恢复时抛错。成功后清除该错误。

`restore()` 等待此前接受的写入；只有该次恢复仍为最近恢复且开始后没有用户动作时才应用。再次选择相同模式也属于新动作。损坏数据、未知版本/配方和非法覆盖保留现有有效状态并报告、抛错；被较新动作或释放淘汰的恢复返回 false。恢复不把系统实际外观写成偏好。

dispose 后停止通知、拒绝修改并忽略迟到恢复；释放前已经接受的写入继续完成，宿主仍可 await flush。不同实例使用同一存储键的冲突策略由宿主提供，库没有进程级写入锁。观察者错误不会撤回已提交主题或阻断其他观察者。

## 验证入口与实际限制

- `node tests/run-core-tests.mjs`：Node 24 的 TypeScript 转换执行实际平台无关 `.ets` 逻辑，覆盖数据解析、派生、原生颜色映射值、标量校验、不可变覆盖、模式恢复、恢复竞态、FIFO、失败恢复及释放。原生接口的类型导入在转换时移除；它不是 ArkTS/ArkUI 编译，不执行 ThemeScope、原生主题应用或设备 UI。
- `node scripts/build-native.mjs har`：检查 SDK/Hvigor/OHPM，准备依赖后构建真实 HAR。
- `node scripts/build-native.mjs catalog`：构建依赖 HAR 的原生 catalog HAP。
- `node scripts/build-native.mjs local-test`：通过 Hvigor 执行 HAR 的 Local Test。设备 UI 用例位于 catalog 的 `src/ohosTest/ets/test`，需按实际 DevEco Instrument Test 配置安装并启动示例后运行；5.0.3.403 起的 DevEco 会生成默认测试能力及 runner，因此没有提交旧版模板的 testability/testrunner 目录。

可通过 DEVECO_STUDIO_HOME、DEVECO_SDK_HOME、HVIGORW_BIN 和 OHPM_BIN 指定本机工具；不要将本机 SDK 路径或签名凭据提交到仓库。当前工程声明 compatible/target API 12，以 WithTheme 最低能力为基线，未根据不存在的 SDK 宣称更高目标适配。

2026-12-01 交付环境未定位到可用 DevEco、HarmonyOS SDK、Hvigor 编译器、OHPM 或 HDC。原生构建入口应给出 blocked；HAR/HAP 编译、ArkTS 静态检查、Hypium Local Test、实际明暗切换、系统字号、输入焦点、读屏和设备布局均须在工具可用后验证，不能把 Node 逻辑通过当作这些结果。Scope 及原生映射源码已提供，当前尚无原生运行证据。

官方 API 依据：[主题换肤与 WithTheme](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/theme-skinning/)、[HAR](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V14/har-package-V14/)、[本地测试命令](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-local-test-V5/)、[Instrument Test 目录与生成方式](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-instrument-test-V5/)。具体 SDK 声明与工具版本需在本机可构建环境复核。
