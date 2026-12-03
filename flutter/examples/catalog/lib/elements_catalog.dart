import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'liquid_glass_example_page.dart';
import 'p1_example_panel.dart';

class ElementsCatalog extends StatefulWidget {
  const ElementsCatalog({super.key, this.initialComponent});
  final String? initialComponent;
  @override
  State<ElementsCatalog> createState() => _ElementsCatalogState();
}

class _ElementsCatalogState extends State<ElementsCatalog> {
  final theme = SxxwThemeController(fontFamily: 'CatalogNotoSansSC');
  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: theme,
    child: AnimatedBuilder(
      animation: theme,
      builder: (context, _) => MaterialApp(
        title: 'SXXW Elements',
        debugShowCheckedModeBanner: false,
        theme: theme.lightTheme,
        darkTheme: theme.darkTheme,
        themeMode: theme.mode,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('zh'), Locale('en')],
        locale: const Locale('zh'),
        home: ElementsPage(initialComponent: widget.initialComponent),
      ),
    ),
  );
}

class _Entry {
  const _Entry(this.id, this.group, this.title, this.description, this.icon);
  final String id, group, title, description;
  final IconData icon;
}

const _entries = [
  _Entry(
    'button',
    '操作',
    'Button 按钮',
    '四种外观、五档尺寸与加载状态。',
    Icons.touch_app_outlined,
  ),
  _Entry(
    'icon-button',
    '操作',
    'IconButton 图标按钮',
    '可读名称、提示与禁用状态。',
    Icons.favorite_border,
  ),
  _Entry('input', '输入与选择', 'Input 输入', '标签、清除、只读与外部错误。', Icons.edit_outlined),
  _Entry('search', '输入与选择', 'SearchInput 搜索', '原始文本与明确的提交事件。', Icons.search),
  _Entry(
    'secure',
    '输入与选择',
    'SecureInput 安全文本',
    '受控显隐，不改变文本和选择。',
    Icons.lock_outline,
  ),
  _Entry(
    'checkbox',
    '输入与选择',
    'Checkbox 复选框',
    '紧凑外观、标签激活与受控选择。',
    Icons.check_box_outlined,
  ),
  _Entry(
    'switch',
    '输入与选择',
    'Switch 开关',
    '两种视觉尺寸与独立交互热区。',
    Icons.toggle_on_outlined,
  ),
  _Entry(
    'segmented',
    '输入与选择',
    'Segmented 分段选择',
    '六种组合、重选和失配值。',
    Icons.view_week_outlined,
  ),
  _Entry('card', '数据展示', 'Card 卡片', '表面、内边距、边框和内容组合。', Icons.crop_square),
  _Entry('badge', '数据展示', 'Badge 状态标签', '四类状态，文字补足颜色含义。', Icons.sell_outlined),
  _Entry('divider', '数据展示', 'Divider 分隔线', '水平、垂直与缩进。', Icons.horizontal_rule),
  _Entry(
    'state',
    '状态与反馈',
    'Empty / StateView 空状态',
    '空白、错误、加载与宿主动作。',
    Icons.inbox_outlined,
  ),
  _Entry(
    'skeleton',
    '状态与反馈',
    'Skeleton 骨架',
    '同组时钟与内容实例保留。',
    Icons.view_stream_outlined,
  ),
  _Entry(
    'progress',
    '状态与反馈',
    'Progress 加载',
    '不定进度与减少动画适配。',
    Icons.hourglass_empty,
  ),
  _Entry(
    'dialog',
    '组件级呈现',
    'Dialog 对话框',
    '确认、取消、返回与遮罩关闭。',
    Icons.web_asset_outlined,
  ),
  _Entry(
    'sheet',
    '组件级呈现',
    'Sheet / ChoiceSheet 面板',
    '可滚动内容和类型化选择。',
    Icons.vertical_align_bottom,
  ),
  _Entry('menu', '组件级呈现', 'Menu 菜单', '选择菜单与动作菜单分别使用。', Icons.more_horiz),
  _Entry(
    'app-bar',
    '导航外观与布局',
    'AppBar 顶部栏',
    '标题、宿主 leading 和操作区。',
    Icons.web_asset,
  ),
  _Entry('tab-bar', '导航外观与布局', 'TabBar 标签栏', '滚动、等宽与重选事件。', Icons.tab_outlined),
  _Entry(
    'liquid-glass-tab-bar',
    '导航外观与布局',
    'LiquidGlassTabBar 主底栏',
    '可选玻璃底栏，宿主持有页面与选中值。',
    Icons.blur_on,
  ),
  _Entry(
    'overlay',
    '导航外观与布局',
    'Overlay / Layers 蒙层',
    '局部层级、模糊与前景点击隔离。',
    Icons.layers_outlined,
  ),
  _Entry(
    'p1-radio',
    'P1 输入与选择',
    'RadioGroup 单选',
    '类型化单选、禁用、键盘与重选。',
    Icons.radio_button_checked,
  ),
  _Entry(
    'p1-mixed',
    'P1 输入与选择',
    'MixedCheckbox 三态',
    '明确的部分选择与参考激活循环。',
    Icons.indeterminate_check_box_outlined,
  ),
  _Entry('p1-slider', 'P1 数值与日期', 'Slider 滑杆', '连续/离散、端点和受控拒绝。', Icons.tune),
  _Entry(
    'p1-date',
    'P1 数值与日期',
    'DatePicker 日期',
    '严格纯日期、草稿确认和取消。',
    Icons.calendar_today_outlined,
  ),
  _Entry(
    'p1-date-range',
    'P1 数值与日期',
    'DateRangePicker 范围',
    '日期边界、禁用日与范围草稿。',
    Icons.date_range_outlined,
  ),
  _Entry(
    'p1-popup',
    'P1 组件级呈现',
    'Popup / Popover',
    '锚定内容、上下换边与一次性结果。',
    Icons.chat_bubble_outline,
  ),
  _Entry(
    'p1-tooltip',
    'P1 组件级呈现',
    'Tooltip 提示',
    '触屏与键盘可达的信息提示。',
    Icons.info_outline,
  ),
  _Entry(
    'p1-progress',
    'P1 展示与输入组合',
    'Progress 确定进度',
    '圆形/线形、确定/不定与减少动画。',
    Icons.donut_large,
  ),
  _Entry(
    'p1-count-badge',
    'P1 展示与输入组合',
    'Count / Dot Badge',
    '计数上限、零值和可读圆点。',
    Icons.notifications_none,
  ),
  _Entry(
    'p1-input-combinations',
    'P1 展示与输入组合',
    'Input 输入组合',
    '数字串格式化、输入对与局部动作。',
    Icons.text_fields,
  ),
];

/// Catalog shell: desktop sidebar and compact directory/drawer lead to the same
/// real component pages. It does not depend on the proposed route package.
class ElementsPage extends StatefulWidget {
  const ElementsPage({super.key, this.initialComponent});
  final String? initialComponent;
  @override
  State<ElementsPage> createState() => _ElementsPageState();
}

class _ElementsPageState extends State<ElementsPage> {
  String? selected;
  SxxwThemeController? _theme;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final host = SxxwThemeScope.maybeOf(context);
    _theme ??= SxxwThemeController(
      initial: host?.settings,
      fontFamily:
          host?.fontFamily ??
          Theme.of(context).textTheme.bodyMedium?.fontFamily,
      builder: host?.builder,
    );
  }

  @override
  void dispose() {
    _theme?.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    selected = widget.initialComponent;
  }

  _Entry? get entry => _entries.where((e) => e.id == selected).firstOrNull;
  void _select(_Entry e, {bool closeDrawer = false}) {
    if (closeDrawer) Navigator.of(context).pop();
    setState(() => selected = e.id);
  }

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: _theme!,
    child: AnimatedBuilder(
      animation: _theme!,
      builder: (context, _) {
        final dark =
            _theme!.mode == ThemeMode.dark ||
            _theme!.mode == ThemeMode.system &&
                MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        final data = dark ? _theme!.darkTheme : _theme!.lightTheme;
        final colors = data.extension<SxxwColors>()!;
        return Theme(
          data: data.copyWith(
            appBarTheme: data.appBarTheme.copyWith(
              backgroundColor: colors[SxxwColorToken.backgroundWidget],
              shape: Border(
                bottom: BorderSide(color: colors[SxxwColorToken.borderPrimary]),
              ),
            ),
          ),
          child: Builder(builder: _layout),
        );
      },
    ),
  );

  Widget _layout(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final compact = bounds.maxWidth < 900;
      final current = entry;
      final colors = context.sxxwColors;
      return Scaffold(
        appBar: SxxwAppBar(
          title: Text(current?.title ?? 'SXXW Elements'),
          leading: current == null
              ? (Navigator.of(context).canPop()
                    ? SxxwIconButton(
                        icon: const Icon(Icons.arrow_back),
                        semanticLabel: '返回主题目录',
                        onPressed: () => Navigator.of(context).maybePop(),
                      )
                    : null)
              : SxxwIconButton(
                  icon: const Icon(Icons.arrow_back),
                  semanticLabel: '返回组件目录',
                  onPressed: () => setState(() => selected = null),
                ),
          actions: [
            SxxwIconButton(
              key: const ValueKey('element-theme-toggle'),
              icon: Icon(
                Theme.of(context).brightness == Brightness.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
              semanticLabel: '切换预览明暗',
              onPressed: () => unawaited(
                _theme!.setMode(
                  Theme.of(context).brightness == Brightness.dark
                      ? ThemeMode.light
                      : ThemeMode.dark,
                ),
              ),
            ),
            if (compact)
              Builder(
                builder: (context) => SxxwIconButton(
                  icon: const Icon(Icons.menu),
                  semanticLabel: '打开组件目录',
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
              ),
          ],
        ),
        drawer: compact
            ? Drawer(
                width: 280,
                shape: const RoundedRectangleBorder(),
                backgroundColor: colors[SxxwColorToken.backgroundWidget],
                child: SafeArea(child: _navigation(context, closeDrawer: true)),
              )
            : null,
        body: SafeArea(
          child: Row(
            children: [
              if (!compact)
                Container(
                  width: 220,
                  decoration: BoxDecoration(
                    color: colors[SxxwColorToken.backgroundWidget],
                    border: BorderDirectional(
                      end: BorderSide(
                        color: colors[SxxwColorToken.borderPrimary],
                      ),
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: _navigation(context),
                  ),
                ),
              Expanded(
                child: current == null
                    ? _directory(context, compact)
                    : _ComponentPage(
                        key: ValueKey(current.id),
                        entry: current,
                        compact: compact,
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _navigation(BuildContext context, {bool closeDrawer = false}) =>
      ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text('通用控件目录'),
          ),
          for (final group in _entries.map((e) => e.group).toSet()) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(
                group,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
            for (final e in _entries.where((e) => e.group == group))
              ListTile(
                dense: true,
                selected: selected == e.id,
                title: Text(e.title),
                onTap: () => _select(e, closeDrawer: closeDrawer),
              ),
          ],
        ],
      );

  Widget _directory(BuildContext context, bool compact) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 820),
      child: ListView(
        key: const ValueKey('elements-directory'),
        padding: EdgeInsets.fromLTRB(
          compact ? 20 : 40,
          compact ? 24 : 32,
          compact ? 20 : 40,
          120,
        ),
        children: [
          Text(
            '通用控件',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '按组件查看样式、状态和交互。所有预览复用当前主题，由宿主持有输入和选择。',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              height: 1.6,
              color: context.sxxwColors[SxxwColorToken.contentSecondary],
            ),
          ),
          for (final group in _entries.map((e) => e.group).toSet()) ...[
            const SizedBox(height: 32),
            Text(
              group,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 16),
            for (final e in _entries.where((e) => e.group == group))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SxxwCard(
                  padding: EdgeInsets.zero,
                  border: BorderSide(
                    color: context.sxxwColors[SxxwColorToken.borderPrimary],
                  ),
                  child: ListTile(
                    key: ValueKey('component-${e.id}'),
                    leading: Icon(e.icon),
                    title: Text(e.title),
                    subtitle: Text(e.description),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _select(e),
                  ),
                ),
              ),
          ],
        ],
      ),
    ),
  );
}

enum _Option { all, saved, disabled, missing }

class _ComponentPage extends StatefulWidget {
  const _ComponentPage({super.key, required this.entry, required this.compact});
  final _Entry entry;
  final bool compact;
  @override
  State<_ComponentPage> createState() => _ComponentPageState();
}

class _ComponentPageState extends State<_ComponentPage> {
  SxxwThemeController? _previewTheme;
  bool _ownsTheme = false;
  final input = TextEditingController();
  final search = TextEditingController();
  final secure = TextEditingController();
  final inputFocus = FocusNode();
  bool enabled = true, reduce = false, rtl = false;
  bool checked = false,
      switched = false,
      obscured = true,
      loading = false,
      skeletonLoading = true;
  bool reversed = false, longLabels = false, overlayVisible = true;
  double scale = 1;
  int revealedTab = 0;
  _Option selected = _Option.all;
  int operations = 0, changes = 0, reselects = 0;
  String result = '尚未操作';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inherited = SxxwThemeScope.maybeOf(context);
    if (_previewTheme == null) {
      _ownsTheme = inherited == null;
      _previewTheme =
          inherited ??
          SxxwThemeController(
            fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          );
    }
  }

  @override
  void dispose() {
    input.dispose();
    search.dispose();
    secure.dispose();
    inputFocus.dispose();
    if (_ownsTheme) _previewTheme?.dispose();
    super.dispose();
  }

  List<SxxwOption<_Option>> get options {
    final list = [
      SxxwOption(value: _Option.all, label: longLabels ? '全部内容' : '全部'),
      SxxwOption(value: _Option.saved, label: longLabels ? '已保存内容' : '收藏'),
      const SxxwOption(value: _Option.disabled, label: '禁用', enabled: false),
    ];
    return reversed ? list.reversed.toList() : list;
  }

  void _change(_Option value) => setState(() {
    selected = value;
    changes++;
  });
  void _record() => setState(() => operations++);

  @override
  Widget build(BuildContext context) {
    final preview = _previewTheme!;
    return SxxwThemeScope(
      controller: preview,
      child: AnimatedBuilder(
        animation: preview,
        builder: (context, _) {
          final dark =
              preview.mode == ThemeMode.dark ||
              preview.mode == ThemeMode.system &&
                  Theme.of(context).brightness == Brightness.dark;
          return Theme(
            data: dark ? preview.darkTheme : preview.lightTheme,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations:
                    MediaQuery.disableAnimationsOf(context) || reduce,
                textScaler: scale == 1
                    ? MediaQuery.textScalerOf(context)
                    : TextScaler.linear(scale),
              ),
              child: Directionality(
                textDirection: rtl
                    ? TextDirection.rtl
                    : Directionality.of(context),
                child: Builder(
                  builder: (context) => Material(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: ListView(
                          key: const ValueKey('elements-component-list'),
                          padding: EdgeInsets.fromLTRB(
                            widget.compact ? 20 : 40,
                            widget.compact ? 24 : 32,
                            widget.compact ? 20 : 40,
                            120,
                          ),
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.entry.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.entry.description,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    height: 1.6,
                                    color:
                                        context.sxxwColors[SxxwColorToken
                                            .contentSecondary],
                                  ),
                            ),
                            const SizedBox(height: 16),
                            if (_motionDescription(widget.entry.id)
                                case final String description) ...[
                              _card(
                                '动效演示',
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      description,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(height: 1.6),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        const Expanded(child: Text('减弱动画')),
                                        SxxwSwitch(
                                          value:
                                              reduce ||
                                              MediaQuery.disableAnimationsOf(
                                                context,
                                              ),
                                          semanticLabel: '减弱动画',
                                          onChanged:
                                              MediaQuery.disableAnimationsOf(
                                                this.context,
                                              )
                                              ? null
                                              : (v) =>
                                                    setState(() => reduce = v),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            ExpansionTile(
                              key: const ValueKey('element-adaptations'),
                              title: const Text('状态与适配'),
                              tilePadding: EdgeInsets.zero,
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('禁用交互'),
                                  value: !enabled,
                                  onChanged: (v) =>
                                      setState(() => enabled = !v),
                                ),
                                if (_motionDescription(widget.entry.id) == null)
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('减弱动画'),
                                    value:
                                        reduce ||
                                        MediaQuery.disableAnimationsOf(context),
                                    onChanged:
                                        MediaQuery.disableAnimationsOf(
                                          this.context,
                                        )
                                        ? null
                                        : (v) => setState(() => reduce = v),
                                  ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('从右向左'),
                                  value: rtl,
                                  onChanged: (v) => setState(() => rtl = v),
                                ),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('文字大小'),
                                  trailing: DropdownButton<double>(
                                    value: scale,
                                    items: [
                                      for (final value in [1.0, 1.5, 2.0])
                                        DropdownMenuItem(
                                          value: value,
                                          child: Text('${value}×'),
                                        ),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => scale = v!),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ..._examples(context),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    String description,
    List<Widget> cards,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      ),
      const SizedBox(height: 6),
      _note(context, description),
      const SizedBox(height: 16),
      for (final card in cards)
        Padding(padding: const EdgeInsets.only(bottom: 16), child: card),
      const SizedBox(height: 16),
    ],
  );
  Widget _note(BuildContext context, String text) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      height: 1.6,
      color: context.sxxwColors[SxxwColorToken.contentSecondary],
    ),
  );
  Widget _card(String caption, Widget child) =>
      _PreviewCard(caption: caption, child: child);

  List<Widget> _examples(BuildContext context) {
    if (widget.entry.id.startsWith('p1-')) {
      return [P1ExamplePanel(component: widget.entry.id, enabled: enabled)];
    }
    switch (widget.entry.id) {
      case 'button':
        return [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              liveRegion: true,
              child: SxxwBadge(
                key: const ValueKey('element-operation-count'),
                label: '操作次数：$operations',
              ),
            ),
          ),
          const SizedBox(height: 24),
          _section(context, '基础样式', '可用按钮记录宿主事件；禁用和加载不会增加次数。', [
            for (final variant in SxxwButtonVariant.values)
              _card(
                variant.name,
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SxxwButton(
                    key: ValueKey('element-button-${variant.name}'),
                    variant: variant,
                    enabled: enabled,
                    onPressed: _record,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add),
                        const SizedBox(width: 8),
                        Text(
                          {
                            'filled': '主要操作',
                            'tonal': '次要操作',
                            'outlined': '描边操作',
                            'text': '辅助操作',
                          }[variant.name]!,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ]),
          _section(context, '五档尺寸', '尺寸是视觉配方；默认交互热区至少 48，大字可以增长。', [
            for (final size in SxxwControlSize.values)
              _card(
                '${size.height.toInt()} · 视觉高度',
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SxxwButton(
                    size: size,
                    enabled: enabled,
                    onPressed: _record,
                    child: const Text('按钮示例'),
                  ),
                ),
              ),
          ]),
          _section(context, '禁用与加载', '加载保留文案占位和可访问名称，由宿主决定结束。', [
            _card(
              'Disabled',
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwButton(onPressed: null, child: Text('不可用操作')),
              ),
            ),
            _card(
              'Loading',
              Wrap(
                spacing: 8,
                children: [
                  SxxwButton(
                    loading: loading,
                    enabled: enabled,
                    onPressed: () => setState(() => loading = true),
                    child: const Text('开始加载'),
                  ),
                  SxxwButton(
                    variant: SxxwButtonVariant.text,
                    onPressed: () => setState(() => loading = false),
                    child: const Text('结束加载'),
                  ),
                ],
              ),
            ),
          ]),
        ];
      case 'icon-button':
        return [
          _section(context, '名称与状态', '图标按钮有独立名称，悬停提示和读屏使用同一文案。', [
            _card(
              '正常 / 禁用',
              Row(
                children: [
                  SxxwIconButton(
                    icon: const Icon(Icons.favorite_border),
                    semanticLabel: '收藏内容',
                    enabled: enabled,
                    onPressed: _record,
                  ),
                  const SxxwIconButton(
                    icon: Icon(Icons.delete_outline),
                    semanticLabel: '不可用删除',
                    onPressed: null,
                  ),
                ],
              ),
            ),
            _card('宿主事件', Text('操作次数：$operations')),
          ]),
        ];
      case 'input':
        return [
          _section(
            context,
            '标准输入',
            '视觉表面 40，输入与清除动作的交互区独立；文本由宿主 controller 持有。',
            [
              _card(
                'Label / Hint / Clear',
                SxxwInput(
                  key: const ValueKey('element-input'),
                  controller: input,
                  focusNode: inputFocus,
                  enabled: enabled,
                  label: '通用输入',
                  hint: '输入中文后切换明暗',
                  helper: '输入、光标和组合范围保持',
                  clearable: true,
                  clearLabel: '清除输入',
                ),
              ),
              _card(
                'Read only',
                const SxxwInput(
                  initialValue: '可阅读、可选择、不可编辑',
                  label: '只读内容',
                  readOnly: true,
                  clearable: true,
                ),
              ),
              _card(
                'Error / Helper',
                const SxxwInput(
                  initialValue: '示例内容',
                  label: '外部错误',
                  error: '错误由宿主提供',
                ),
              ),
              _card(
                'Multiline',
                const SxxwInput(
                  label: '多行内容',
                  maxLines: 3,
                  hint: '自然增长，保留系统文字缩放',
                ),
              ),
            ],
          ),
        ];
      case 'search':
        return [
          _section(context, '输入与提交', '不自动裁剪、请求或防抖。提交按钮把原始字符串通知宿主。', [
            _card(
              'Search / Clear',
              SxxwSearchInput(
                controller: search,
                enabled: enabled,
                label: '搜索内容',
                clearLabel: '清除搜索',
                onSubmitted: (v) => setState(() => result = '收到：$v'),
              ),
            ),
            _card('提交结果', Text(result)),
          ]),
        ];
      case 'secure':
        return [
          _section(context, '安全文本与受控显隐', '显隐只更新配置，不重写文本和选区；只读、禁用均不允许显隐动作。', [
            _card(
              'Visible / Obscured',
              SxxwSecureInput(
                key: const ValueKey('element-secure'),
                controller: secure,
                enabled: enabled,
                label: '安全文本',
                showTextLabel: '显示安全文本',
                hideTextLabel: '隐藏安全文本',
                obscured: obscured,
                onObscuredChanged: (v) => setState(() => obscured = v),
              ),
            ),
            _card(
              'Read only',
              const SxxwSecureInput(
                initialValue: '只读安全内容',
                label: '只读安全文本',
                readOnly: true,
                showTextLabel: '显示只读内容',
                hideTextLabel: '隐藏只读内容',
              ),
            ),
          ]),
        ];
      case 'checkbox':
        return [
          _section(context, '受控选择与状态', '点击方框或标签均发送一次变化；程序化同步不发送用户事件。', [
            _card(
              '交互',
              SxxwCheckbox(
                key: const ValueKey('element-checkbox'),
                value: checked,
                enabled: enabled,
                label: '接收提醒',
                onChanged: (v) => setState(() {
                  checked = v;
                  changes++;
                }),
              ),
            ),
            _card(
              '状态对照',
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SxxwCheckbox(value: false, label: '未选中'),
                  SxxwCheckbox(value: true, label: '已选中'),
                  SxxwCheckbox(value: true, label: '已选且禁用', enabled: false),
                ],
              ),
            ),
            _card(
              '外部更新',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('当前：$checked · 事件：$changes'),
                  SxxwButton(
                    variant: SxxwButtonVariant.tonal,
                    onPressed: () => setState(() => checked = !checked),
                    child: const Text('程序化更新'),
                  ),
                ],
              ),
            ),
          ]),
        ];
      case 'switch':
        return [
          _section(
            context,
            '两档尺寸 · 同一受控值',
            '轨道 40×24 / 28×16，物理左关右开，交互区 48×48。',
            [
              _card(
                'Medium / Small',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final size in SxxwSwitchSize.values)
                      Row(
                        children: [
                          Expanded(child: Text(size.name)),
                          SxxwSwitch(
                            key: ValueKey('element-switch-${size.name}'),
                            value: switched,
                            size: size,
                            enabled: enabled,
                            semanticLabel: '${size.name} 演示开关',
                            onChanged: (v) => setState(() {
                              switched = v;
                              changes++;
                            }),
                          ),
                        ],
                      ),
                    Text('当前：$switched · 事件：$changes'),
                    const SizedBox(height: 12),
                    SxxwButton(
                      variant: SxxwButtonVariant.tonal,
                      onPressed: () => setState(() => switched = !switched),
                      child: const Text('程序化更新'),
                    ),
                  ],
                ),
              ),
              for (final size in SxxwSwitchSize.values)
                _card(
                  '${size.name} · 状态对照',
                  Wrap(
                    spacing: 12,
                    children: [
                      for (final on in [false, true])
                        SxxwSwitch(
                          value: on,
                          size: size,
                          semanticLabel: '${size.name} 固定$on',
                        ),
                      for (final on in [false, true])
                        SxxwSwitch(
                          value: on,
                          size: size,
                          enabled: false,
                          semanticLabel: '${size.name} 禁用$on',
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ];
      case 'segmented':
        return [
          _card(
            '动态配置',
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('当前：${selected.name} · 变化：$changes · 重选：$reselects'),
                Wrap(
                  spacing: 8,
                  children: [
                    SxxwButton(
                      variant: SxxwButtonVariant.text,
                      onPressed: () => setState(() => reversed = !reversed),
                      child: const Text('重排选项'),
                    ),
                    SxxwButton(
                      variant: SxxwButtonVariant.text,
                      onPressed: () => setState(() => longLabels = !longLabels),
                      child: const Text('切换长文案'),
                    ),
                    SxxwButton(
                      variant: SxxwButtonVariant.text,
                      onPressed: () =>
                          setState(() => selected = _Option.missing),
                      child: const Text('传入失配值'),
                    ),
                    SxxwButton(
                      variant: SxxwButtonVariant.text,
                      onPressed: () => setState(() => selected = _Option.all),
                      child: const Text('恢复选择'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          for (final variant in SxxwSegmentedVariant.values)
            _section(context, variant.name, '小尺寸内容宽度；中尺寸等分。空值不自动选择，禁用项不产生事件。', [
              _card(
                'Small',
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SxxwSegmented<_Option>(
                    options: options,
                    value: selected,
                    enabled: enabled,
                    variant: variant,
                    onChanged: _change,
                    onReselect: (_) => setState(() => reselects++),
                  ),
                ),
              ),
              _card(
                'Medium',
                SxxwSegmented<_Option>(
                  size: SxxwSegmentedSize.medium,
                  options: options,
                  value: selected,
                  enabled: enabled,
                  variant: variant,
                  onChanged: _change,
                ),
              ),
            ]),
        ];
      case 'card':
        return [
          _section(context, '内容容器', '卡片不隐含点击行为；裁剪和边框由调用方明确选择。', [
            _card('默认表面与内边距', const SxxwCard(child: Text('卡片承载可组合内容。'))),
            _card(
              '显式边框与组合',
              SxxwCard(
                border: BorderSide(
                  color: context.sxxwColors[SxxwColorToken.borderPrimary],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('内容与动作由宿主提供'),
                    const SizedBox(height: 12),
                    SxxwButton(
                      enabled: enabled,
                      onPressed: _record,
                      child: Text('操作次数：$operations'),
                    ),
                  ],
                ),
              ),
            ),
          ]),
        ];
      case 'badge':
        return [
          _section(context, '四种状态', '状态有文字名称，不只靠颜色表达。', [
            for (final tone in SxxwStatusTone.values)
              _card(
                tone.name,
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SxxwBadge(
                    label: {
                      'info': '提示',
                      'success': '成功',
                      'warning': '注意',
                      'error': '错误',
                    }[tone.name]!,
                    tone: tone,
                  ),
                ),
              ),
          ]),
        ];
      case 'divider':
        return [
          _section(context, '方向与缩进', '装饰性分隔不会产生多余读屏节点。', [
            _card(
              'Horizontal',
              const Column(
                children: [
                  Text('上方内容'),
                  SxxwDivider(indent: 12, endIndent: 12),
                  Text('下方内容'),
                ],
              ),
            ),
            _card(
              'Vertical',
              const SizedBox(
                height: 64,
                child: Row(
                  children: [
                    Expanded(child: Text('左侧')),
                    SxxwDivider(axis: Axis.vertical),
                    Expanded(child: Text('右侧')),
                  ],
                ),
              ),
            ),
          ]),
        ];
      case 'state':
        return [
          _section(context, '通用状态', '图标、文案和动作注入；不会读取账户或自动发起请求。', [
            _card(
              'Empty',
              const SxxwEmpty(title: '暂无内容', description: '之后的内容会显示在这里'),
            ),
            _card(
              'Error / Action',
              SxxwStateView(
                kind: SxxwStateKind.error,
                title: '暂时无法显示',
                description: '重试仅通知宿主',
                action: SxxwButton(
                  enabled: enabled,
                  onPressed: _record,
                  child: Text('重试次数：$operations'),
                ),
              ),
            ),
            _card(
              'Loading',
              const SxxwStateView(
                kind: SxxwStateKind.loading,
                title: '内容加载中',
                description: '状态由宿主决定',
              ),
            ),
          ]),
        ];
      case 'skeleton':
        return [
          _section(context, '占位与内容保留', '同组共享时钟。隐藏内容保留实例，隔离点击、焦点、语义和计时。', [
            _card(
              'Loading / Content',
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SxxwButton(
                      variant: SxxwButtonVariant.tonal,
                      onPressed: () =>
                          setState(() => skeletonLoading = !skeletonLoading),
                      child: Text(skeletonLoading ? '显示内容' : '显示骨架'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SxxwSkeletonView(
                    loading: skeletonLoading,
                    skeleton: const Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SxxwSkeleton(height: 28),
                        SizedBox(height: 12),
                        SxxwSkeleton(),
                        SizedBox(height: 8),
                        SxxwSkeleton(width: 160),
                      ],
                    ),
                    child: const SxxwInput(
                      initialValue: '切回骨架再显示，内容实例仍保留',
                      label: '内容输入',
                    ),
                  ),
                ],
              ),
            ),
            _card(
              '独立扫光',
              const SxxwSkeleton(
                key: ValueKey('element-skeleton-standalone'),
                height: 28,
              ),
            ),
          ]),
        ];
      case 'progress':
        return [
          _section(context, '不定进度', '不显示虚构百分比；减弱动画使用静态等待图形。', [
            _card(
              '16 / 24 / 32',
              const Wrap(
                spacing: 24,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SxxwProgress(size: 16, semanticLabel: '小尺寸加载'),
                  SxxwProgress(semanticLabel: '加载中'),
                  SxxwProgress(size: 32, semanticLabel: '大尺寸加载'),
                ],
              ),
            ),
          ]),
        ];
      case 'dialog':
        return [
          _section(context, '当前作用域内呈现', '宿主明确选择确认或取消；返回和遮罩使用不同结果。', [
            _card(
              '确认 / 取消 / 关闭',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwButton(
                  key: const ValueKey('element-open-dialog'),
                  enabled: enabled,
                  onPressed: () => _dialog(context),
                  child: const Text('打开确认对话框'),
                ),
              ),
            ),
            _card(
              '宿主结果',
              Text(result, key: const ValueKey('element-presentation-result')),
            ),
          ]),
        ];
      case 'sheet':
        return [
          _section(context, '内容面板与选择面板', '有界滚动避让键盘；关闭只由宿主请求完成一次。', [
            _card(
              'Content sheet',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwButton(
                  enabled: enabled,
                  onPressed: () => _sheet(context),
                  child: const Text('打开内容面板'),
                ),
              ),
            ),
            _card(
              'Typed choice sheet',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwButton(
                  variant: SxxwButtonVariant.tonal,
                  enabled: enabled,
                  onPressed: () => _choice(context),
                  child: const Text('打开选项面板'),
                ),
              ),
            ),
            _card('宿主结果', Text(result)),
          ]),
        ];
      case 'menu':
        return [
          _section(context, '选择与动作', '空菜单和全禁用菜单不可打开；取消不提交值。', [
            _card(
              'Selection menu',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwMenu<_Option>(
                  options: options,
                  value: selected,
                  enabled: enabled,
                  semanticLabel: '选择类型',
                  label: '类型化选择菜单',
                  onSelected: (v) => setState(() {
                    selected = v;
                    result = '选择：${v.name}';
                  }),
                ),
              ),
            ),
            _card(
              'Action menu',
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SxxwActionMenu(
                  semanticLabel: '操作菜单',
                  label: '操作菜单',
                  enabled: enabled,
                  actions: [
                    SxxwMenuAction(
                      id: 'copy',
                      label: '复制',
                      icon: Icons.copy,
                      onPressed: () => setState(() => result = '宿主收到复制请求'),
                    ),
                    SxxwMenuAction(
                      id: 'disabled',
                      label: '不可用操作',
                      enabled: false,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
            _card(
              'Empty / Disabled',
              SxxwMenu<int>(
                options: const [],
                semanticLabel: '空菜单',
                label: '空菜单',
                onSelected: (_) {},
              ),
            ),
            _card('宿主事件', Text(result)),
          ]),
        ];
      case 'app-bar':
        return [
          _section(context, '导航外观', 'leading 只调用宿主动作；控件不维护导航栈。', [
            _card(
              'Title / Leading / Actions',
              SxxwAppBar(
                title: const Text('示例标题'),
                leading: SxxwIconButton(
                  icon: const Icon(Icons.arrow_back),
                  semanticLabel: '请求返回',
                  onPressed: enabled ? _record : null,
                ),
                actions: [
                  SxxwIconButton(
                    icon: const Icon(Icons.close),
                    semanticLabel: '请求关闭',
                    onPressed: enabled ? _record : null,
                  ),
                ],
              ),
            ),
            _card('宿主请求', Text('请求次数：$operations')),
          ]),
        ];
      case 'tab-bar':
        return [
          _section(context, '受控标签栏', '变更与重选分开，标签不持有内容页。', [
            _card(
              'Scrollable',
              SxxwTabBar<_Option>(
                options: options,
                value: selected,
                onChanged: enabled ? _change : null,
                onReselect: (_) => setState(() => reselects++),
              ),
            ),
            _card(
              'Equal width',
              SxxwTabBar<_Option>(
                options: options,
                value: selected,
                isScrollable: false,
                onChanged: enabled ? _change : null,
                onReselect: (_) => setState(() => reselects++),
              ),
            ),
            _card(
              '外部同步',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('当前：${selected.name} · 变化：$changes · 重选：$reselects'),
                  SxxwButton(
                    variant: SxxwButtonVariant.text,
                    onPressed: () => setState(() => selected = _Option.saved),
                    child: const Text('程序化选择收藏'),
                  ),
                ],
              ),
            ),
            _card(
              '横向显露与长文案',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SxxwTabBar<int>(
                    options: [
                      for (var i = 0; i < 8; i++)
                        SxxwOption(
                          value: i,
                          label: [
                            '最近',
                            '常用',
                            '稍后阅读',
                            '离线内容',
                            '共享条目',
                            '归档记录',
                            '帮助说明',
                            '偏好设置',
                          ][i],
                        ),
                    ],
                    value: revealedTab,
                    onChanged: (value) => setState(() => revealedTab = value),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      SxxwButton(
                        variant: SxxwButtonVariant.text,
                        onPressed: () => setState(() => revealedTab = 0),
                        child: const Text('选择第一项'),
                      ),
                      SxxwButton(
                        variant: SxxwButtonVariant.text,
                        onPressed: () => setState(() => revealedTab = 7),
                        child: const Text('选择最后一项'),
                      ),
                    ],
                  ),
                  const Text('已可见时保留手动滚动位置。标签显露仅滚动本条，不移动外层正文。'),
                ],
              ),
            ),
          ]),
        ];
      case 'liquid-glass-tab-bar':
        return [
          _section(
            context,
            '主底栏使用场景',
            '本次指定参考是 ALiquidGlassTabBar；不另建一份 MainTabBar 实现。',
            [
              _card(
                '独立预览',
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SxxwButton(
                    key: const ValueKey('element-open-liquid-glass'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            LiquidGlassExamplePage(theme: _previewTheme!),
                      ),
                    ),
                    child: const Text('打开玻璃主底栏'),
                  ),
                ),
              ),
              _card(
                'classic / standard',
                const Text(
                  '64 高 · 20 水平/垂直留白 · 图标 24 · 标签 11 · 放大 1.15。颜色跟随当前主题；选中与重选由示例宿主持有。',
                ),
              ),
              _card(
                '接入边界',
                const Text(
                  '使用可选 sxxw_elements_glass 包。启动前初始化 shader；Scaffold.extendBody 为 true。第三方 plugin 的 iOS 下限为 15，原 P0 core 不引入该依赖。',
                ),
              ),
            ],
          ),
        ];
      case 'overlay':
        return [
          _section(context, '蒙层与前景', '背景点击仅通知宿主；前景与蒙层处于独立局部层级。', [
            _card(
              '宿主控制',
              SxxwButton(
                variant: SxxwButtonVariant.tonal,
                onPressed: () =>
                    setState(() => overlayVisible = !overlayVisible),
                child: const Text('切换局部蒙层'),
              ),
            ),
            for (final blur in [false, true])
              _card(
                blur ? 'Blur' : 'No blur',
                SizedBox(
                  height: 200,
                  child: SxxwLayerStack(
                    fit: StackFit.expand,
                    children: [
                      const SxxwLayerChild(
                        layer: SxxwLayer.base,
                        child: SxxwCard(child: Text('背景内容')),
                      ),
                      if (overlayVisible)
                        SxxwLayerChild(
                          layer: SxxwLayer.overlay,
                          child: SxxwOverlay(
                            blur: blur,
                            backgroundLabel: '请求关闭蒙层',
                            onBackgroundTap: () =>
                                setState(() => overlayVisible = false),
                          ),
                        ),
                      if (overlayVisible)
                        SxxwLayerChild(
                          layer: SxxwLayer.modal,
                          child: Center(
                            child: SxxwCard(
                              child: SxxwButton(
                                enabled: enabled,
                                onPressed: _record,
                                child: Text('前景计数：$operations'),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ]),
        ];
      default:
        throw StateError('Unknown component ${widget.entry.id}');
    }
  }

  Future<void> _dialog(BuildContext context) async {
    final answer = await showSxxwDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context, handle) => SxxwDialog(
        title: '确认操作',
        content: const Text('这是通用确认内容，不包含业务请求。'),
        closeLabel: '关闭对话框',
        onCloseRequested: () => handle.dismiss(SxxwDismissReason.cancelled),
        actions: [
          SxxwButton(
            variant: SxxwButtonVariant.text,
            onPressed: () => handle.dismiss(SxxwDismissReason.cancelled),
            child: const Text('取消'),
          ),
          SxxwButton(
            onPressed: () => handle.confirm('已确认'),
            child: const Text('确认'),
          ),
        ],
      ),
    );
    if (mounted)
      setState(
        () => result = answer.isConfirmed
            ? answer.value!
            : _dismissLabel(answer.reason),
      );
  }

  Future<void> _sheet(BuildContext context) async {
    final answer = await showSxxwSheet<String>(
      context: context,
      builder: (context, handle) => SxxwSheet(
        title: '内容面板',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SxxwInput(label: '面板中的输入', hint: '键盘不会遮住操作区'),
            for (var i = 0; i < 8; i++)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('长内容由面板提供有界滚动。'),
              ),
          ],
        ),
        closeLabel: '关闭内容面板',
        onCloseRequested: () => handle.dismiss(SxxwDismissReason.cancelled),
        actions: [
          SxxwButton(
            onPressed: () => handle.confirm('面板完成'),
            child: const Text('完成'),
          ),
        ],
      ),
    );
    if (mounted)
      setState(
        () => result = answer.isConfirmed
            ? answer.value!
            : _dismissLabel(answer.reason),
      );
  }

  Future<void> _choice(BuildContext context) async {
    final answer = await showSxxwChoiceSheet<_Option>(
      context: context,
      title: '选择内容',
      options: options,
      value: selected,
      closeLabel: '取消选择',
    );
    if (mounted)
      setState(() {
        if (answer.isConfirmed) selected = answer.value!;
        result = answer.isConfirmed
            ? '选择：${answer.value!.name}'
            : _dismissLabel(answer.reason);
      });
  }
}

/// Preview above, caption below. Example layout follows the reference UI kit;
/// no reference code, branded assets, or proprietary fonts are copied.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.caption, required this.child});
  final String caption;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = context.sxxwColors;
    return Container(
      decoration: BoxDecoration(
        color: c[SxxwColorToken.backgroundWidget],
        borderRadius: BorderRadius.circular(8),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c[SxxwColorToken.borderPrimary]),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
            child: child,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: c[SxxwColorToken.backgroundPage],
              border: Border(
                top: BorderSide(color: c[SxxwColorToken.borderPrimary]),
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(8),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
              child: Text(
                caption,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: c[SxxwColorToken.contentSecondary],
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _dismissLabel(SxxwDismissReason reason) => switch (reason) {
  SxxwDismissReason.confirmed => '已确认',
  SxxwDismissReason.cancelled => '已取消',
  SxxwDismissReason.barrier => '点击背景关闭',
  SxxwDismissReason.back => '返回关闭',
  SxxwDismissReason.programmatic => '程序关闭',
  SxxwDismissReason.hostRemoved => '呈现容器已关闭',
};

String? _motionDescription(String id) => switch (id) {
  'checkbox' => '反复点击复选框，观察勾形分段绘制与 240/220ms 弹跳；快速反向从当前画面继续。',
  'switch' => '切换两档开关或点击程序化更新，观察 220ms 弹簧位移与滑块挤压。',
  'segmented' => '在选项间连续切换，再调整顺序与文案。一个共享滑块在 220ms 内跟随实际宽度伸缩，文字颜色过渡 120ms。',
  'input' ||
  'search' ||
  'secure' => '点击输入区改变焦点，悬停清除或显隐图标，观察 120ms 边框和附属图标颜色过渡。文本与选区由原 controller 保留。',
  'skeleton' => '同组骨架共享 1400ms 扫光，独立骨架使用自己的时钟；点击显示内容可观察 180ms 淡入。切回加载仍保留输入实例。',
  'dialog' => '打开对话框观察 150ms 淡入淡出；关闭结果在退场及内容卸载后交付。',
  'sheet' => '内容面板上移淡入 220ms、下移淡出 180ms；选项面板采用原生配方上移 250ms、退出 200ms。',
  'menu' => '打开菜单观察 300ms 尺寸揭示与逐项淡入；取消和选择都可在入场过程中中断动画。',
  'tab-bar' => '切换标签观察 120ms 文字与下划线过渡；程序化选择超出视口的标签时，在 160ms 内滚到可见位置。',
  _ => null,
};
