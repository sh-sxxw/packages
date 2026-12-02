import 'package:flutter/material.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_elements_glass/sxxw_elements_glass.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

/// The example host owns selection, page content and theme. The glass component
/// only receives tabs and reports selections, including reselecting a tab.
class LiquidGlassExamplePage extends StatefulWidget {
  const LiquidGlassExamplePage({super.key, required this.theme});
  final SxxwThemeController theme;
  @override
  State<LiquidGlassExamplePage> createState() => _LiquidGlassExamplePageState();
}

class _LiquidGlassExamplePageState extends State<LiquidGlassExamplePage> {
  late Future<void> _ready = SxxwLiquidGlassTabBar.initialize();
  int _selected = 0, _reselections = 0;
  bool _reduced = false;
  static const _labels = ['首页', '浏览', '消息', '设置'];
  static const _icons = [
    Icons.home_outlined,
    Icons.explore_outlined,
    Icons.mail_outline,
    Icons.settings_outlined,
  ];

  @override
  Widget build(BuildContext context) => SxxwThemeScope(
    controller: widget.theme,
    child: AnimatedBuilder(
      animation: widget.theme,
      builder: (context, _) {
        final dark =
            widget.theme.mode == ThemeMode.dark ||
            widget.theme.mode == ThemeMode.system &&
                MediaQuery.platformBrightnessOf(context) == Brightness.dark;
        return Theme(
          data: dark ? widget.theme.darkTheme : widget.theme.lightTheme,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations:
                  _reduced || MediaQuery.disableAnimationsOf(context),
            ),
            child: Builder(
              builder: (context) => FutureBuilder<void>(
                future: _ready,
                builder: (context, snapshot) {
                  final ready =
                      snapshot.connectionState == ConnectionState.done &&
                      !snapshot.hasError;
                  final colors = context.sxxwColors;
                  return Scaffold(
                    extendBody: true,
                    appBar: SxxwAppBar(
                      title: const Text('LiquidGlassTabBar 主底栏'),
                      leading: SxxwIconButton(
                        icon: const Icon(Icons.arrow_back),
                        semanticLabel: '返回底栏说明',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      actions: [
                        SxxwIconButton(
                          icon: const Icon(Icons.brightness_6_outlined),
                          semanticLabel: '切换明暗',
                          onPressed: () => widget.theme.setMode(
                            dark ? ThemeMode.light : ThemeMode.dark,
                          ),
                        ),
                      ],
                    ),
                    body: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors[SxxwColorToken.backgroundPage],
                            colors[SxxwColorToken.backgroundControl],
                            colors[SxxwColorToken.brandDefaultOpacity],
                          ],
                        ),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: ListView(
                          padding: EdgeInsets.fromLTRB(
                            24,
                            24,
                            24,
                            SxxwLiquidGlassTabBar.extent +
                                MediaQuery.viewPaddingOf(context).bottom +
                                24,
                          ),
                          children: [
                            Text(
                              '${_labels[_selected]} · 宿主持有页面',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '选中下标：$_selected · 再次选择：$_reselections 次',
                              key: const ValueKey('glass-selection-result'),
                            ),
                            const SizedBox(height: 24),
                            SxxwCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('受控切换与重选'),
                                  const SizedBox(height: 12),
                                  SxxwButton(
                                    variant: SxxwButtonVariant.tonal,
                                    onPressed: () => setState(
                                      () => _selected =
                                          (_selected + 1) % _labels.length,
                                    ),
                                    child: const Text('程序化选择下一项'),
                                  ),
                                  Row(
                                    children: [
                                      const Expanded(child: Text('减弱动画')),
                                      SxxwSwitch(
                                        value: _reduced,
                                        semanticLabel: '底栏减弱动画',
                                        onChanged: (value) =>
                                            setState(() => _reduced = value),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            for (var i = 0; i < 6; i++) ...[
                              SxxwCard(
                                child: Row(
                                  children: [
                                    Icon(_icons[i % _icons.length], size: 32),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Text(
                                        '${_labels[_selected]} · 示例内容 ${i + 1}\n滚动背景用于观察玻璃与指示器。',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            if (!ready)
                              SxxwCard(
                                child: snapshot.hasError
                                    ? Column(
                                        children: [
                                          const Text('玻璃资源初始化失败'),
                                          SxxwButton(
                                            onPressed: () => setState(
                                              () => _ready =
                                                  SxxwLiquidGlassTabBar.initialize(),
                                            ),
                                            child: const Text('重新准备'),
                                          ),
                                        ],
                                      )
                                    : const SxxwProgress(
                                        semanticLabel: '正在准备玻璃底栏',
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    bottomNavigationBar: ready
                        ? SxxwLiquidGlassTabBar(
                            selectedIndex: _selected,
                            onSelected: (value) => setState(() {
                              if (value == _selected) _reselections++;
                              _selected = value;
                            }),
                            tabs: [
                              for (var i = 0; i < _labels.length; i++)
                                SxxwLiquidGlassTab(
                                  icon: Icon(_icons[i]),
                                  label: _labels[i],
                                ),
                            ],
                          )
                        : null,
                  );
                },
              ),
            ),
          ),
        );
      },
    ),
  );
}
