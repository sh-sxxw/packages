# 鸿蒙 elements P1 验收

2026-12-03。elements HAR 与 catalog HAP 使用 DevEco CLI 26.0.0.865 和 SDK API 26 构建。原生交互在 API 26 ARM64 手机模拟器 SxxwThemeQA20261201 上验证。工程继续声明 API 12。

## 最终合并源码

| 检查 | 实际结果 |
| --- | --- |
| elements 模型、动效与玻璃数学 | 46/46 通过，使用 Node 24 |
| theme 平台无关逻辑 | 16/16 通过，使用 Node 24 |
| elements HAR 与 catalog HAP | 两项均构建成功。HAP 为供模拟器安装的未签名开发包 |
| 数字输入退格 | 两次 HDC 按键使用同一 TextInput。首次跨过分组符，显示仍为 `12,345.60`。第二次删除前一位数字，显示 `1,345.60`，规范值为 `1345.60`，宿主收到一次值变化 |
| Slider 端点 | 原生拖动请求精确到非对称区间上限 `1` |
| Popover 结算 | 禁用状态下程序打开立即结算。启用后可以打开，按 Back 正常关闭 |

当前 84 项构建与测试输入逐字节匹配验收时的冻结副本。HAR SHA-256 为 `029cb1bfe04ee6344aa46e4effd820052cdc47158641aa08ff59a9ad2eea66dc`。最终 HAP SHA-256 为 `595aaa566775c71c91456b565ba1e992c3d42e99a96c839278b915d24df11177`。验收使用冻结目录中的产物，工作区 build 目录中的旧产物另有对应批次。

本机证据与最终产物位于 `/private/var/folders/y7/3rqh9bvd3rj14dwvjg6v09hm0000gn/T/sxxw-p1-fix-qhhu2s_r/`。

- `evidence/harmony-group-delete-sha256.txt`、`evidence/harmony-integrated-final.log` 记录源码与产物指纹。完整构建输入核查见 `/tmp/sxxw-p1-final-harmony-audit.json`。
- `evidence/harmony-elements-har-group-delete.log`、`evidence/harmony-catalog-hap-group-delete.log` 记录最终构建。
- `evidence/harmony-native-group-delete/summary.json` 记录三项原生结果。同目录保留真实布局树与执行记录。
- `packages/harmony/packages/elements/build/default/outputs/default/elements.har` 和 `packages/harmony/examples/catalog/build/default/outputs/default/catalog-default-unsigned.hap` 为验收产物。

## 历史批次与覆盖边界

较早的构建分别验证了日期换肤与草稿、输入对身份与换行、键盘避让、局部动作、进度和角标。五类控件的 15 项动效记录与十页的 20 张明暗截图各自对应历史 HAP。证据索引见 `/tmp/sxxw-p1-harmony-final-evidence-index.json`。

前一次原生退格曾留下未分组文本，证据在 `evidence/harmony-native-review-lean-settled/`。最终修复使用 API 12 删除及 pre-IME 钩子，并在新 HAP 上复验了连续两次退格。

本轮设备范围是 API 26 手机模拟器。API 12 运行时、真机、实体键盘、完整中文拼音预编辑和读屏未在本轮验证。专用模拟器已在验收后关闭。
