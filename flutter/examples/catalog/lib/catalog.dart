import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sxxw_theme/sxxw_theme.dart';
import 'elements_catalog.dart';

/// A theme consumer using only Flutter's native Material controls.
class ThemeCatalog extends StatefulWidget {
  const ThemeCatalog({super.key});
  @override
  State<ThemeCatalog> createState() => _ThemeCatalogState();
}

class _ThemeCatalogState extends State<ThemeCatalog> {
  final theme = SxxwThemeController(
    initial: SxxwThemeSettings(mode: ThemeMode.dark),
    // The example host owns this OFL font; the SDK keeps platform defaults.
    fontFamily: 'CatalogNotoSansSC',
  );
  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: theme,
    child: Builder(
      builder: (context) {
        final current = SxxwThemeScope.of(context);
        return MaterialApp(
          title: 'SXXW Theme',
          debugShowCheckedModeBanner: false,
          theme: current.lightTheme,
          darkTheme: current.darkTheme,
          themeMode: current.mode,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('zh'), Locale('en')],
          locale: const Locale('zh'),
          home: const CatalogPage(),
        );
      },
    ),
  );
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  final input = TextEditingController();
  final focus = FocusNode();
  bool selected = true;
  double ratio = .5;

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = SxxwThemeScope.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SXXW Theme'),
          actions: [
            IconButton(
              tooltip: '通用控件',
              icon: const Icon(Icons.widgets_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ElementsPage()),
              ),
            ),
            IconButton(
              tooltip: '宿主品牌覆盖示例',
              icon: const Icon(Icons.palette_outlined),
              onPressed: () => unawaited(
                controller.setBrandColor(
                  controller.settings.brandColor == null
                      ? const Color(0xff7755cc)
                      : null,
                ),
              ),
            ),
            IconButton(
              tooltip: '恢复初始主题',
              icon: const Icon(Icons.restart_alt),
              onPressed: () => unawaited(controller.reset()),
            ),
            const SizedBox(width: 12),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: '原生控件'),
              Tab(text: '基础颜色'),
              Tab(text: '设计基础'),
              Tab(text: '组件角色'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 24,
                runSpacing: 12,
                children: [
                  Text('同一份 token · 标准黑亮主题', style: theme.textTheme.bodyMedium),
                  SegmentedButton<ThemeMode>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('系统')),
                      ButtonSegment(value: ThemeMode.light, label: Text('亮色')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('黑色')),
                    ],
                    selected: {controller.mode},
                    onSelectionChanged: (values) =>
                        unawaited(controller.setMode(values.single)),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _page(context, [
                    _heading(
                      context,
                      '标准主题',
                      '下列控件均为 Flutter Material 原生控件，样式来自 sxxw_theme。',
                    ),
                    _section(
                      context,
                      '操作',
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          FilledButton(
                            onPressed: () {},
                            child: const Text('主要操作'),
                          ),
                          FilledButton.tonal(
                            onPressed: () {},
                            child: const Text('中性填充'),
                          ),
                          OutlinedButton(
                            onPressed: () {},
                            child: const Text('边框操作'),
                          ),
                          TextButton(
                            onPressed: () {},
                            child: const Text('文字操作'),
                          ),
                          const FilledButton(
                            onPressed: null,
                            child: Text('禁用'),
                          ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '文本输入',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            key: const ValueKey('preserved-input'),
                            controller: input,
                            focusNode: focus,
                            decoration: const InputDecoration(
                              labelText: '内容',
                              hintText: '输入文字后切换主题，内容和光标保留',
                              prefixIcon: Icon(Icons.edit_outlined),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const TextField(
                            enabled: false,
                            decoration: InputDecoration(
                              labelText: '禁用状态',
                              hintText: '不可编辑',
                            ),
                          ),
                          const SizedBox(height: 20),
                          const TextField(
                            decoration: InputDecoration(
                              labelText: '错误状态',
                              errorText: '这是宿主提供的错误说明，并非输入校验规则',
                            ),
                          ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '选择与进度',
                      Column(
                        children: [
                          Wrap(
                            spacing: 24,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: selected,
                                    onChanged: (v) =>
                                        setState(() => selected = v!),
                                  ),
                                  const Text('已选状态'),
                                ],
                              ),
                              Switch(
                                value: selected,
                                onChanged: (v) => setState(() => selected = v),
                              ),
                              const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  value: .7,
                                  strokeWidth: 3,
                                ),
                              ),
                            ],
                          ),
                          Slider(
                            value: ratio,
                            onChanged: (v) => setState(() => ratio = v),
                          ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '表面与弹层',
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('内容表面', style: theme.textTheme.titleLarge),
                              const SizedBox(height: 12),
                              Text(
                                '背景、内容、描边与品牌色分别来自共享语义，不依赖业务主题或全局实例。',
                                style: theme.textTheme.bodyMedium!.copyWith(
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _dialog(context),
                                    child: const Text('查看对话框'),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => _sheet(context),
                                    child: const Text('查看底部面板'),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: '原生菜单',
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'one',
                                        child: Text('菜单选项'),
                                      ),
                                      PopupMenuItem(
                                        enabled: false,
                                        child: Text('禁用选项'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ]),
                  _page(context, [
                    _heading(context, '基础颜色', '66 项基础 token。半透明色块显示在当前页面表面上。'),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final e in context.sxxwColors.values.entries)
                          _swatch(context, e.key.name, e.value),
                      ],
                    ),
                  ]),
                  _page(context, [
                    _heading(context, '设计基础', '九档字号、十五档间距、圆角、断点与动效来自共享数据。'),
                    _section(
                      context,
                      '标准字号',
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final size in SxxwTextSize.values)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Text(
                                '${size.name.substring(1)}  主题与文字 Aa',
                                style: TextStyle(
                                  fontSize: context.sxxwFoundations.fontSize(
                                    size,
                                  ),
                                  height: 1.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '固定间距',
                      Column(
                        children: [
                          for (final spacing in SxxwSpacingToken.values)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 56,
                                    child: Text(spacing.name.substring(1)),
                                  ),
                                  Container(
                                    width: context.sxxwFoundations.spacing(
                                      spacing,
                                    ),
                                    height: 8,
                                    color: theme.colorScheme.primary,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '圆角',
                      Wrap(
                        spacing: 20,
                        runSpacing: 20,
                        children: [
                          for (final r in SxxwRadiusToken.values)
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primaryContainer,
                                    border: Border.all(
                                      color: theme.colorScheme.primary,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      context.sxxwFoundations.radius(
                                        r,
                                        side: 56,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(r.name),
                              ],
                            ),
                        ],
                      ),
                    ),
                    _section(
                      context,
                      '作用域与断点',
                      LayoutBuilder(
                        builder: (context, constraints) => Text(
                          '当前内容宽度 ${constraints.maxWidth.toStringAsFixed(0)} · ${context.sxxwFoundations.classify(MediaQuery.sizeOf(context).width).name}\n断点上限 768 / 1024 / 1280；分类不自动决定宿主布局。',
                          style: theme.textTheme.bodyMedium!.copyWith(
                            height: 1.5,
                          ),
                        ),
                      ),
                    ),
                    _section(
                      context,
                      '时长',
                      Text(
                        SxxwMotionDuration.values
                            .map(
                              (t) =>
                                  '${t.name} ${context.sxxwFoundations.duration(t).inMilliseconds}ms',
                            )
                            .join(' · '),
                        style: theme.textTheme.bodyMedium!.copyWith(
                          height: 1.5,
                        ),
                      ),
                    ),
                  ]),
                  _page(context, [
                    _heading(
                      context,
                      '组件角色',
                      '112 项角色供宿主或后续组件消费；角色存在不表示对应 elements 已实现。',
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final e in context.sxxwComponents.values.entries)
                          _swatch(context, e.key.name, e.value),
                      ],
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _page(BuildContext context, List<Widget> children) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 1088),
    child: ListView(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 16 : 32),
      children: [...children, const SizedBox(height: 32)],
    ),
  ),
);

Widget _heading(BuildContext context, String title, String description) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(
            description,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
              height: 1.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );

Widget _section(BuildContext context, String title, Widget child) => Padding(
  padding: const EdgeInsets.only(bottom: 32),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 16),
      child,
    ],
  ),
);

Widget _swatch(BuildContext context, String name, Color color) => SizedBox(
  width: 152,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        height: 54,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Theme.of(context).colorScheme.outline),
        ),
      ),
      const SizedBox(height: 8),
      SelectableText(
        name,
        style: Theme.of(context).textTheme.bodySmall!.copyWith(height: 1.5),
      ),
      Text(
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}  α ${color.a.toStringAsFixed(2)}',
        style: Theme.of(context).textTheme.bodySmall!.copyWith(
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  ),
);

Future<void> _dialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('同源主题的对话框'),
    content: const Text('这里使用 Flutter 原生 AlertDialog，继承当前主题的表面、文字、描边和圆角。'),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('关闭'),
      ),
    ],
  ),
);

Future<void> _sheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('同源主题的底部面板', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          const Text('圆角只作用于顶部，主题设置由宿主持有。'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    ),
  ),
);
