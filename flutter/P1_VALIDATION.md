# Flutter elements P1 验收

2026-12-03。实际工具链为 Flutter 3.47.7、Dart 3.13.5 与 Xcode 27.1。原生验证使用 iOS 27.0（24A434）专用模拟器。声明下限仍为 Flutter 3.41 和 Dart 3.11。

## 最终合并源码

| 检查 | 结果 |
| --- | --- |
| `sxxw_elements` 组件包测试 | 116/116 通过 |
| catalog 示例测试 | 10/10 通过 |
| 静态分析 | 组件包与示例均通过 |
| iOS 原生集成 App | 5 组业务测试通过，保留 9 张截图。测试框架另外报告一项 tearDown |
| iOS 普通示例 App | 1 项 XCUITest 通过。目录、Slider、单日草稿、Popover、数字输入、范围间距各有明暗截图，共 12 张 |

集成 App 使用 `integration_test/elements_p1_native_test.dart`，覆盖选择、Slider、日期与范围草稿、Popover/Tooltip、输入和展示。Slider 验证拖动端点、短尾段相邻刻度和大区间步进。数字输入验证正反向选区、换肤后同一编辑器与焦点、连续两次退格及一次规范值回调。普通 App 使用 `lib/elements_main.dart`，另行构建并实际巡检页面。

## 源码与产物

147 项构建与测试输入均与冻结源一致，清单内容 SHA-256 为 `48de44fe20e018c6c694da891e9a95d4b317945fed1292f14c238396ad98bd6a`。本机证据索引见 `/tmp/sxxw-p1-flutter-final/source-merged-after-ordinary-build.json` 与 `/tmp/sxxw-p1-flutter-final/root-independent-current-audit.json`。

- 集成 App 的 kernel SHA-256 为 `7c95a36c83faa0fedd07fa808eae6ef85ee7ffd9bcaf9c60afe1a83a9290cc1b`。原生报告、驱动日志、截图及指纹集中在 `/tmp/sxxw-p1-flutter-final/peer-merged-native/`。
- 普通 App 位于 `/tmp/sxxw-p1-flutter-final/ordinary-v3/Runner.app`，kernel SHA-256 为 `97f7d08f4e42c7ae51c97c749f7154b427a4faf575098dca6f122b87de47ffc3`。包清单与已安装 App 内容均有核对记录。
- 普通巡检的 XCUITest 结果为 `/tmp/sxxw-p1-flutter-final/ordinary-visual/Visual27-attempt3.xcresult`。截图位于同目录的 `verified/`，并附 `images-manifest.json`。

## 历史批次与覆盖边界

较早集成批次出现启动中断和换肤后焦点断言失败，分别保留在当时的执行日志中。最终合并版通过原焦点断言。普通示例巡检前两次分别遇到 Popover 定位和目录导航定位，最终只调整临时巡检夹具。

较早的包级 review 9 项、Slider 精度 6 项和选区 4 项均有独立红绿记录。iOS 27 编辑验证使用现有 Flutter 编辑通道。物理键盘、真人中文拼音候选、读屏、实体机、Android 和 Web 设备运行未在本批验收。
