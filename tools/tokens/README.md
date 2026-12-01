# 统一 theme token 工具

唯一设计数据源是 [theme.json](../../design/tokens/theme.json)。实现按用户要求对齐参考 a_theme 的标准黑/亮主题；旧字号/间距兼容档位和编辑器断点不纳入标准。没有复制参考主题控制器或组件源码，来源与许可事实见 [参考审计](../../docs/reference-audit.md)。

## 数据契约

- 66 个基础色同时保留稳定 camelCase ID、精确 CSS 名称和 light/dark 值。
- 颜色编码为非预乘 sRGB `[R,G,B,A]`：RGB 是 0…255 整数，alpha 是 0…1 浮点值，不能先量化为 8-bit ARGB。
- 112 个组件颜色角色只提供设计数据，不代表任何 elements 已实现；27 个通用语义别名不包含参考库的 4 个 trade 字段。
- 角色表达式为基础色 ID、`#RRGGBB`、`#RRGGBBAA` 或 `token@alpha`；最后一种替换 alpha，不是再次乘 alpha。
- 133 个标量覆盖九档字号、文字角色、15 档间距、圆角、断点、层级、动效时长/曲线和控件尺寸。motion.duration 单位是毫秒；radius.circle 是比例。
- 显式覆盖 brandDefault 后重算两项派生透明色；派生项显式覆盖优先。brandDefaultDim/Ink 等其余基准色不自行套用平台 seed 算法。

## 生成与漂移检查

要求 Python 3.9+，不依赖第三方 Python 包：

```sh
python3 tools/tokens/generate.py
python3 tools/tokens/generate.py --check
```

生成位置固定为：

- [Swift](../../swift/Sources/SXXWThemeCore/Generated/TokenData.swift)
- [Flutter](../../flutter/packages/sxxw_theme/lib/src/generated/token_data.dart)
- [ArkTS](../../harmony/packages/theme/src/main/ets/generated/TokenData.ets)

每个文件携带 canonical JSON 的 SHA256。修改只在 JSON 中进行，随后重新生成三端；不要单独格式化、手改生成文件。`--check` 比较完整输出并在缺失或漂移时失败。生产主题实现没有对参考仓库的运行时依赖。

## 参考核对

若本机有参考源码，解析核对基础色和组件映射：

```sh
python3 tools/tokens/generate.py --check --reference /path/to/a_packages/a_theme
```

`reference.py` 只解析白名单形式的 Dart 字面量与角色表达式，不执行源文件。基础数值另通过实际 Flutter API 核对，避免用同一个解析器证明自己：

```sh
python3 tools/tokens/audit_reference.py --reference /path/to/a_packages/a_theme
```

该工具在本仓被忽略的 `.planning/` 下创建临时 Flutter 测试宿主，通过 path 依赖只读访问参考包；不在参考仓生成文件。它导出参考公共 API 的 410 组颜色向量、两套共 266 个标量值和 CSS 名称，与 canonical 数据逐项比较，临时宿主结束后删除。需要可用 Flutter 和 flutter_test 依赖；缓存完整时可加 `--offline`，Flutter 不在 PATH 时用 `--flutter /absolute/path/to/flutter`。

参考核对依赖外部源码和工具链，不是默认生成步骤，也不把过去输出当作当前平台验收。采用新的参考快照时同步 JSON 的 provenance、审计说明和验证记录。
