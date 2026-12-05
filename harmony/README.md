# HarmonyOS packages

`packages/theme` 与 [packages/elements](packages/elements/README.md) 是独立 HAR；`examples/catalog` 是消费二者的原生 ArkUI 示例 HAP。elements 提供P0与P1通用控件，P1本轮验收状态见 [P1 验收记录](P1_VALIDATION.md)；route、交易组件和Toast/a_toast未实现。生成的 `TokenData.ets` 来自仓库统一 token 文件，请使用仓库生成器更新，不手改。

示例文件与启动步骤见 [catalog README](examples/catalog/README.md)。用户追加的玻璃主底栏提供 API12 独立兼容实现；可选 API26 系统 Tabs 材质使用独立 product/bundle，见 [原生玻璃预览](examples/native-glass-preview/README.md)，不改变默认 catalog 或 SDK 的最低版本。

当前能力包括 66 个基础色、112 个组件角色、27 个通用语义角色、133 个排版/间距/圆角/断点/层级/动效标量；与统一数据保持相同的明暗值和表达式。`SxxwTheme.cssName` 可以取得基础色对应的 CSS 名称。语义角色提供数据引用，不引入账户或交易行为。

## 接入

在消费模块的 `oh-package.json5` 中加入本地依赖 `"@sxxw/theme": "file:<theme模块相对路径>"`，通过 `@sxxw/theme` 导入。工作区 catalog 展示了完整接入，不需要注册全局实例。

1. 宿主创建并持有 `SxxwThemeController`，将它交给 `SxxwThemeScope` 的 `controller` 参数；`content` 接收 `SxxwThemeContent`，通过其中的 `theme` 读取当前主题。
2. 通过 `setMode` 在 system/light/dark 间切换。Scope 使用所属 UIAbility 的当前配置、环境事件和主题生命周期刷新系统模式；宿主自定义非 UIAbility 环境时应通过 `setSystemAppearance` 提供当前外观。
3. `SxxwThemeOverrides` 和 `SxxwThemeConfig` 采用只读字段及私有复制 Map；`withColor`、`withComponentColor`、`withSemanticColor`、`withScalar` 返回新配置。未指定外观的颜色覆盖作用于明暗两种模式；指定外观则仅影响该模式。
4. 单项 `without...` 恢复继承；`resetColors` 保留标量，`resetScalars` 保留颜色，controller 的 `reset` 恢复构造时的初始配置。
5. 一个 Scope 生命周期内保持 controller 身份稳定。Scope 释放自己的环境监听和订阅，不销毁注入实例；宿主在其他消费者结束后调用 `dispose`，可重复释放。

`content` 应通过词法闭包调用宿主 builder，并直接转发上下文：

```ts
@Builder
private catalog($$: SxxwThemeContent) {
  Text($$.theme.appearance)
}

// 在宿主 build() 的原生根容器内：
SxxwThemeScope({
  controller: this.controller,
  content: ($$: SxxwThemeContent) => { this.catalog($$); }
})
```

ArkUI 的 `@BuilderParam` 直接接收 `this.catalog` 时，调用中的 `this` 指向接收方 Scope；闭包保留宿主的输入状态和嵌套 controller。Scope 使用单个对象字面量创建响应式上下文，消费 builder 应直接读取 `$$.theme`。转发时不要先提取 theme 再包装为新对象，这会在普通箭头函数中截断响应式引用，令 UI 停留在初始主题。每一层嵌套作用域都遵循此写法，切换时无须重建输入控件。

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
- `node scripts/build-native.mjs glass-preview`：仅显式构建 API26 系统 Tabs 材质预览；独立 bundle `site.sxxw.elementsglasspreview`。
- `node tests/run-elements-tests.mjs` 执行 elements 实际 P0/P1 模型、动效与玻璃数学。当前 59 项通过，新增 3 项回归覆盖 Slider 的同号极值网格及中点舍入。提取测试覆盖无框架逻辑，设备交互验证 ArkUI 行为。构建和设备验收见 [P1 验收记录](P1_VALIDATION.md)。
- `python3 tests/run-native-p1.py --help`：列出P1真实HDC交互/键盘/呈现帧检查的明确target、HAP和新产物目录参数。只对本任务选定设备运行；历史报告不能替代本次结果。
- `node scripts/build-native.mjs local-test`：通过 Hvigor 执行 HAR 的 Local Test。设备 UI 用例位于 catalog 的 `src/ohosTest/ets/test`，需按实际 DevEco Instrument Test 配置安装并启动示例后运行；5.0.3.403 起的 DevEco 会生成默认测试能力及 runner，因此没有提交旧版模板的 testability/testrunner 目录。

可通过 `DEVECO_STUDIO_HOME`、`DEVECO_SDK_HOME`、`HVIGORW_BIN` 和 `OHPM_BIN` 指定本机工具；独立 CLI 可通过 `HARMONY_COMMAND_LINE_TOOLS_HOME` 指向包含 `bin/hvigorw`、`bin/ohpm` 和 `sdk/` 的目录。构建脚本也会按版本倒序检查 `~/.harmony/command-line-tools-*`，并在 `JAVA_HOME` 未设置时检查 `~/.harmony/jdks/`；独立 CLI 使用其配套 Node。不要将本机 SDK 路径或签名凭据提交到仓库。默认 SDK/catalog 声明 compatible/target API 12，以 WithTheme 最低能力为基线；使用较新 SDK 编译不改变该声明。唯一显式可选 `glassPreview` product 的 compatible/target 为 `26.0.0`，原生材质预览与默认产品分别构建和验收。

2026-12-01 原生验收已通过：在 `~/.harmony/` 发现独立 CLI 26.0.0.865，使用 Hvigor 6.26.9、OHPM 26.0.0.630 和 SDK API 26 构建 HAR/HAP，并在专用 ARM64 phone 模拟器运行。模拟器为 26.0.0.402，设备报告 OpenHarmony 7.0.0.105 / API 26。工程 compatible/target 仍为 `5.0.0(12)`，没有提高最低版本；本次设备结果覆盖 API 26，尚不等于 API 12 设备验收。

通过 HDC/uitest 实际输入“中文主题保留123”并切换 light、dark、system：文字与焦点保留，TextInput 的原生节点身份保持不变。通过系统“显示和亮度”切换深色再回浅色，system 模式正确跟随，输入继续保留；独立复测不主动收键盘，两个系统外观返回应用后焦点也保持。明暗预览在交互记录后另行主动隐藏键盘取得，不能将收键盘后的 focused=false 当作切换丢失焦点。PNG 像素核对页面背景为 light `#F4F5F8` / dark `#08080B`，标题主色为 `#16181E` / `#ECECF3`，按钮白字与品牌蓝也一致。中文由实际截图和独立 OCR 核对。

纯逻辑测试 16 项通过；Hypium Local Test 与 Instrument Test 本轮未运行，设备交互结果来自真实 uitest、布局树和截图，不以 Node 测试替代。系统字号、读屏、实体机及 API 12 运行时不在本轮设备验收范围。完整状态见 [验证记录](../docs/theme-validation.md)。

官方 API 依据：[主题换肤与 WithTheme](https://developer.huawei.com/consumer/cn/doc/HarmonyOS-Guides/theme-skinning/)、[Builder 参数与引用传递](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-v5/arkts-builder-V5/)、[BuilderParam 与宿主上下文](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-v5/arkts-builderparam-V5/)、[HAR](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V14/har-package-V14/)、[本地测试命令](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-local-test-V5/)、[Instrument Test 目录与生成方式](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides-V5/ide-instrument-test-V5/)。
