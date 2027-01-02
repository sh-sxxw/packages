# packages 任务规范

[项目指引](AGENTS.md)定义模块依赖与实现边界。先判断变更属于公共设计数据、平台解析还是消费控件。

| 任务 | 本仓技能 | 交付依据 |
| --- | --- | --- |
| App 首次接入、升级、跨页换肤或原生视图与控件样式不一致 | [$packages-theme](.agents/skills/packages-theme/SKILL.md) 与 [$packages-elements](.agents/skills/packages-elements/SKILL.md) | 按[接入流程](docs/app-theme.md)从 App 配置追到页面、自有组件和 Elements，核对同源更新及独立宿主隔离 |
| Swift 页面或控件新增主题接口、跨窗口复用或嵌入 SwiftUI | [$packages-theme](.agents/skills/packages-theme/SKILL.md) 与 [$packages-elements](.agents/skills/packages-elements/SKILL.md) | 按[继承规则](docs/app-theme.md#swift-主题继承)检查未挂载、就近继承、显式覆盖、恢复、跨容器移动和原生视图刷新 |
| 增改 token、明暗色、主题作用域、覆盖与恢复 | [$packages-theme](.agents/skills/packages-theme/SKILL.md) | 三端生成表与源数据一致，受影响的解析、切换和消费路径有验证 |
| 控件、动效、输入、组件浮层、导航栏与 SwiftUI 桥接 | [$packages-elements](.agents/skills/packages-elements/SKILL.md) | 对照控件契约，分别验证本体行为和宿主交互，记录平台差异 |

避免过度防御性编程。公开接口按契约校验输入，内部信任类型和已验证的值。保留约定的默认行为，不在各层重复校验或为假设场景添加回退。

## 按受影响平台验证

主题或样式变更先选取使用相同角色的页面、自有组件和 Elements，按[联动验收](docs/app-theme.md#联动验收)验证。仅调整文档时核对示例 API、链接与归属。

- **Swift**　从仓根按 [Package.swift](Package.swift) 选择测试目标，执行 `xcodebuild -scheme SXXWTheme-Package -destination 'platform=iOS Simulator,id=<设备UUID>' -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO test`，替换为实际模拟器。可加 `-only-testing:SXXWElementsTests` 等参数缩小范围。修改继承时覆盖 [UIKit 作用域与构造器](swift/Tests/SXXWElementsTests/UIKitThemeInheritanceTests.swift)、[SwiftUI 省略参数](swift/Tests/SXXWElementsTests/SwiftUIThemeInheritanceTests.swift)及[真实宿主桥接](swift/Examples/ElementsCatalog/Tests/SwiftUIBridgeTests.swift)。宿主测试另见 [ThemeCatalog](swift/Examples/ThemeCatalog/README.md) 与 [ElementsCatalog](swift/Examples/ElementsCatalog/README.md)。
- **HarmonyOS**　在 `harmony/` 用支持 TypeScript 转换的 Node 运行 `node tests/run-core-tests.mjs` 或 `node tests/run-elements-tests.mjs`。按[构建脚本](harmony/scripts/build-native.mjs)运行 `node scripts/build-native.mjs har` 构建主题 HAR，参数换成 `elements` 构建控件 HAR，换成 `catalog` 构建示例 HAP。Node 逻辑测试、原生编译和设备操作分别记录。
- **Flutter**　进入 `flutter/packages/` 下受影响的包执行 `flutter analyze`、`flutter test`。宿主接入另在 [catalog](flutter/examples/catalog/README.md) 验证，涉及原生键盘或插件时使用对应平台。
- **规范与文档**　核对引用、依赖方向与 `git diff --check`，无需构建示例。对照[验收要求](docs/acceptance.md)区分本次结果、历史记录和未运行项。
