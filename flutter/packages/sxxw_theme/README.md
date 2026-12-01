# sxxw_theme

基于仓库共享 token 的 Flutter 主题包：66 基础色、112 组件角色、27 通用语义色、133 数值配置。提供标准黑亮 `ThemeData`、完整 `ThemeExtension.copyWith/lerp`、作用域设置与可选存储。没有 elements、路由、进程唯一主题或业务状态。

```dart
import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

final theme = SxxwThemeController(); // 宿主创建并在销毁时 dispose。

SxxwThemeScope(
  controller: theme,
  child: Builder(builder: (context) {
    final current = SxxwThemeScope.of(context);
    return MaterialApp(
      theme: current.lightTheme,
      darkTheme: current.darkTheme,
      themeMode: current.mode,
      home: const MyPage(),
    );
  }),
);
```

纯静态接入也可直接使用 `SxxwTheme.lightTheme/darkTheme`；不强制状态管理库。`system` 由 MaterialApp 读取所属系统外观，控制器不缓存全局亮度。嵌套 Theme/Scope 与不同 controller 可以独立使用。

## 读取与覆盖

在 build 中读取 `context.sxxwColors[SxxwColorToken.backgroundPage]`、`context.sxxwComponents[SxxwComponentColorToken.inputFill]`、`context.sxxwSemantic['content.primary']` 和 `context.sxxwFoundations`。扩展不可变，完整插值；没有装配时按当前亮度回退标准配置。

```dart
await theme.setMode(ThemeMode.dark);
await theme.setBrandColor(const Color(0xff7755cc));
await theme.setColor(Brightness.dark, SxxwColorToken.backgroundPage,
    const Color(0xff101014));
await theme.setComponentColor(Brightness.dark,
    SxxwComponentColorToken.inputFill, const Color(0xff25252a));
await theme.setScalar('radius.input', 8);
await theme.setScalar('font.size.s14', 15);
await theme.setScalar('radius.input', null); // 清除此项，恢复标准继承。
await theme.reset(); // 恢复该实例构造时的 initial，包括其覆盖。
```

优先级为标准值 → 品牌主色 → 显式基础色 → 派生色重算（派生项显式覆盖优先）→ 组件/语义角色显式覆盖 → 原生样式 builder。品牌只替换 brandDefault，并重算 brandDefaultOpacity 和 brandRangeOpacity 的当前黑亮 alpha；不使用 seed 算法，不修改 Dim/Ink 等其他色。组件角色引用在基础色覆盖后解析。

原生 Material 输入、按钮、表面、菜单、弹层、Checkbox、Switch、Slider、TabBar、文字选择等映射标准配方；全部组件角色同时可作为扩展消费，角色存在不表示对应自定义控件已经实现。组件角色与原生控件并非一一对应；不把某个角色覆盖描述为能改动所有原生部位。宿主的原生样式需要最后通过 `SxxwTheme.build/applyTo` 或 controller 的 `builder` 注入；builder 保留亮度及四种 SXXW 扩展，可合并额外 ThemeExtension，不应整体丢弃 extensions。

字体使用平台默认回退，`fontFamily` 可由宿主提供；不携带参考字体资产，不锁定 TextScaler。Foundation 的标准字号不包含历史 10/36，标准间距不包含旧 56。circle 为比例，读取时传入实际 side；断点按 `<= 768/1024/1280` 分类，不自动布局。减少动画、导航转场和系统栏由宿主/平台处理。

## 存储与生命周期

实现 `SxxwThemeStorage.load/save` 后注入 controller；无 storage 时仅内存。构造不自动读取，宿主按需要在首帧前 `await restore()`。并发 restore 合并；慢读取不能覆盖调用之后的新动作，包括再次选择同一模式。

设置立即生效，返回的 Future 等对应保存结束。写入按单个 controller 的 FIFO 顺序串行执行；错误保留已生效 UI，通过 `lastError` 报告，不从 mutation Future 抛出 IO 错误，也不阻塞后续写入。`persist()` 重试，成功清除错误。`flush()` 等待调用前已接受的写入；dispose 后不通知，已接受 IO 继续，关闭底层存储前先 flush。强杀进程和同键多写入者协调由宿主处理。

Flutter 偏好 schema v1 使用 mode、brand、light/dark 基础色/组件色/语义色覆盖及 scalars。颜色保存为归一化 sRGB `[r,g,b,a]` double，保留 alpha，不转 8-bit ARGB；非法模式、未知版本、未知角色、透明品牌或非法数值拒绝。额外顶层字段忽略；不承诺与其他端或参考库偏好互读/自动迁移。参数错误和 dispose 后操作同步抛异常，存储错误单独报告。

当前只有 standard 配方，不提供 preset catalog、seed 派生、交易语义、运行时设计编辑器或字体下载。参考来源与采用边界见仓库的[参考审计](../../../docs/reference-audit.md)。
