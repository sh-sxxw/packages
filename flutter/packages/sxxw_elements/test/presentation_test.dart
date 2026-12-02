import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget launcher(
  VoidCallback Function(BuildContext) action, {
  GlobalKey<NavigatorState>? navigatorKey,
}) => MaterialApp(
  navigatorKey: navigatorKey,
  theme: SxxwTheme.lightTheme,
  home: Scaffold(
    body: Builder(
      builder: (context) =>
          TextButton(onPressed: action(context), child: const Text('打开')),
    ),
  ),
);

class _DisposeProbe extends StatefulWidget {
  const _DisposeProbe({required this.onDispose, required this.controller});
  final VoidCallback onDispose;
  final TextEditingController controller;
  @override
  State<_DisposeProbe> createState() => _DisposeProbeState();
}

class _DisposeProbeState extends State<_DisposeProbe> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TextField(controller: widget.controller);
}

void main() {
  testWidgets(
    'live presentation keeps a captured local elements style while tokens update',
    (tester) async {
      final theme = SxxwThemeController();
      final handle = SxxwPresentationController<void>();
      final local = theme.lightTheme.copyWith(
        extensions: [
          ...theme.lightTheme.extensions.values,
          const SxxwElementsTheme(
            filledButton: ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(Colors.purple),
            ),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.lightTheme,
          home: SxxwThemeScope(
            controller: theme,
            child: Theme(
              data: local,
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () {
                      unawaited(
                        showSxxwDialog<void>(
                          context: context,
                          controller: handle,
                          builder: (_, _) => SxxwDialog(
                            title: '局部样式',
                            content: SxxwButton(
                              onPressed: () {},
                              child: const Text('动作'),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('打开'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .foregroundColor!
            .resolve({}),
        Colors.purple,
      );
      await theme.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .foregroundColor!
            .resolve({}),
        Colors.purple,
      );
      expect(
        Theme.of(tester.element(find.byType(SxxwDialog))).brightness,
        Brightness.dark,
      );
      handle.dismiss();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      theme.dispose();
    },
  );
  testWidgets('host close dismisses its dialog even with an open child menu', (
    tester,
  ) async {
    final handle = SxxwPresentationController<int>();
    await tester.pumpWidget(
      launcher(
        (context) => () {
          unawaited(
            showSxxwDialog<int>(
              context: context,
              controller: handle,
              builder: (_, _) => SxxwDialog(
                title: '包含菜单',
                content: SxxwMenu<int>(
                  options: const [SxxwOption(value: 1, label: '项目')],
                  semanticLabel: '子菜单',
                  onSelected: (_) {},
                ),
              ),
            ),
          );
        },
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('子菜单'));
    await tester.pumpAndSettle();
    expect(find.text('项目'), findsOneWidget);
    expect(handle.confirm(9), isTrue);
    await tester.pumpAndSettle();
    expect(find.byType(SxxwDialog), findsNothing);
    expect(handle.isCompleted, isTrue);
    expect((await handle.result).value, 9);
  });
  testWidgets(
    'open menu follows a scoped role update without losing its anchor',
    (tester) async {
      final controller = SxxwThemeController();
      await tester.pumpWidget(
        MaterialApp(
          theme: SxxwTheme.lightTheme,
          home: SxxwThemeScope(
            controller: controller,
            child: AnimatedBuilder(
              animation: controller,
              builder: (context, _) => Theme(
                data: controller.mode == ThemeMode.dark
                    ? controller.darkTheme
                    : controller.lightTheme,
                child: Scaffold(
                  body: Center(
                    child: SxxwMenu<int>(
                      options: const [SxxwOption(value: 1, label: '选项')],
                      semanticLabel: '打开菜单',
                      onSelected: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('打开菜单'));
      await tester.pumpAndSettle();
      await controller.setComponentColor(
        Brightness.dark,
        SxxwComponentColorToken.menuFill,
        Colors.purple,
      );
      await controller.setMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      expect(find.text('选项'), findsOneWidget);
      expect(
        tester
            .widgetList<Material>(find.byType(Material))
            .any((material) => material.color == Colors.purple),
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
  testWidgets(
    'confirm locks once but public result waits until content unmounts',
    (tester) async {
      final handle = SxxwPresentationController<String>();
      final input = TextEditingController(text: '草稿');
      var disposed = false, delivered = false;
      late Future<SxxwDismissResult<String>> result;
      await tester.pumpWidget(
        launcher(
          (context) => () {
            result = showSxxwDialog<String>(
              context: context,
              controller: handle,
              builder: (context, handle) => SxxwDialog(
                title: '确认',
                content: _DisposeProbe(
                  controller: input,
                  onDispose: () => disposed = true,
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      expect(handle.confirm('done'), isTrue);
                      expect(handle.dismiss(), isFalse);
                    },
                    child: const Text('确认结果'),
                  ),
                ],
              ),
            );
            unawaited(
              result.then((_) {
                delivered = true;
                expect(disposed, isTrue);
                input.dispose();
              }),
            );
          },
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认结果'));
      await tester.pump();
      expect(handle.isClosing, isTrue);
      expect(delivered, isFalse);
      expect(disposed, isFalse);
      await tester.pumpAndSettle();
      expect((await result).value, 'done');
      expect(handle.isCompleted, isTrue);
      expect(delivered, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'async confirmation does not close until the host explicitly confirms',
    (tester) async {
      final pending = Completer<void>();
      late Future<SxxwDismissResult<int>> result;
      await tester.pumpWidget(
        launcher(
          (context) => () {
            result = showSxxwDialog<int>(
              context: context,
              builder: (context, handle) => SxxwDialog(
                title: '等待宿主',
                content: const Text('业务服务在宿主'),
                actions: [
                  TextButton(
                    onPressed: () async {
                      await pending.future;
                      handle.confirm(7);
                    },
                    child: const Text('提交'),
                  ),
                ],
              ),
            );
          },
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('提交'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('等待宿主'), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect((await result).value, 7);
    },
  );

  testWidgets(
    'cancel, barrier, back, programmatic and host teardown are distinct',
    (tester) async {
      for (final reason in [
        SxxwDismissReason.cancelled,
        SxxwDismissReason.barrier,
        SxxwDismissReason.back,
        SxxwDismissReason.programmatic,
        SxxwDismissReason.hostRemoved,
      ]) {
        final handle = SxxwPresentationController<int>();
        late Future<SxxwDismissResult<int>> result;
        await tester.pumpWidget(
          launcher(
            (context) => () {
              result = showSxxwDialog<int>(
                context: context,
                controller: handle,
                barrierDismissible: true,
                builder: (context, handle) =>
                    const SxxwDialog(title: '对话框', content: Text('内容')),
              );
            },
          ),
        );
        await tester.tap(find.text('打开'));
        await tester.pumpAndSettle();
        switch (reason) {
          case SxxwDismissReason.cancelled:
            handle.dismiss(SxxwDismissReason.cancelled);
          case SxxwDismissReason.barrier:
            await tester.tapAt(const Offset(2, 2));
          case SxxwDismissReason.back:
            await tester.binding.handlePopRoute();
          case SxxwDismissReason.programmatic:
            handle.dismiss();
          case SxxwDismissReason.hostRemoved:
            await tester.pumpWidget(const SizedBox());
          default:
            fail('unexpected test reason');
        }
        await tester.pumpAndSettle();
        expect((await result).reason, reason);
        expect(handle.dismiss(), isFalse);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }
    },
  );

  testWidgets(
    'removing a covered presentation does not pop the unrelated top route',
    (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final handle = SxxwPresentationController<int>();
      late Future<SxxwDismissResult<int>> result;
      await tester.pumpWidget(
        launcher(
          (context) => () {
            result = showSxxwDialog<int>(
              context: context,
              controller: handle,
              builder: (_, _) =>
                  const SxxwDialog(title: '下面的弹层', content: Text('内容')),
            );
          },
          navigatorKey: navigator,
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      unawaited(
        navigator.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('上面的页面')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      handle.dismiss();
      await tester.pumpAndSettle();
      expect((await result).reason, SxxwDismissReason.programmatic);
      expect(find.text('上面的页面'), findsOneWidget);
    },
  );

  testWidgets(
    'allowBack false blocks a user back but not the host close request',
    (tester) async {
      final handle = SxxwPresentationController<int>();
      await tester.pumpWidget(
        launcher(
          (context) => () {
            unawaited(
              showSxxwDialog<int>(
                context: context,
                controller: handle,
                allowBack: false,
                builder: (_, _) =>
                    const SxxwDialog(title: '不允许返回', content: Text('内容')),
              ),
            );
          },
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('不允许返回'), findsOneWidget);
      expect(handle.isClosing, isFalse);
      handle.dismiss();
      await tester.pumpAndSettle();
      expect(handle.isCompleted, isTrue);
    },
  );

  testWidgets(
    'choice sheet returns the original typed value, disabled choice cannot close',
    (tester) async {
      late Future<SxxwDismissResult<int>> result;
      await tester.pumpWidget(
        launcher(
          (context) => () {
            result = showSxxwChoiceSheet<int>(
              context: context,
              title: '选择',
              options: const [
                SxxwOption(value: 17, label: '禁用选项', enabled: false),
                SxxwOption(value: 42, label: '可用选项'),
              ],
            );
          },
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('禁用选项'));
      await tester.pump();
      expect(find.text('可用选项'), findsOneWidget);
      await tester.tap(find.text('可用选项'));
      await tester.pumpAndSettle();
      expect((await result).value, 42);
    },
  );

  testWidgets('mounted presentation and barrier follow the same scoped theme', (
    tester,
  ) async {
    final controller = SxxwThemeController();
    final handle = SxxwPresentationController<void>();
    await tester.pumpWidget(
      SxxwThemeScope(
        controller: controller,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => MaterialApp(
            theme: controller.lightTheme,
            darkTheme: controller.darkTheme,
            themeMode: controller.mode,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () {
                    unawaited(
                      showSxxwDialog<void>(
                        context: context,
                        controller: handle,
                        builder: (context, _) => SxxwDialog(
                          title: '局部主题',
                          content: ColoredBox(
                            key: const ValueKey('live-color'),
                            color:
                                context.sxxwColors[SxxwColorToken.brandDefault],
                            child: const SizedBox(width: 100, height: 30),
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('打开'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await controller.setMode(ThemeMode.dark);
    await controller.setBrandColor(Colors.purple);
    await controller.setSemanticColor(
      Brightness.dark,
      'scrim.scrim',
      const Color(0x9900aa00),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ColoredBox>(find.byKey(const ValueKey('live-color'))).color,
      Colors.purple,
    );
    final barrier = tester.widget<ModalBarrier>(find.byType(ModalBarrier).last);
    expect(barrier.color, const Color(0x9900aa00));
    handle.dismiss();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets(
    'long sheet remains bounded above a keyboard at 320 width and 2x text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final handle = SxxwPresentationController<void>();
      await tester.pumpWidget(
        launcher(
          (context) => () {
            unawaited(
              showSxxwSheet<void>(
                context: context,
                controller: handle,
                builder: (context, _) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2),
                    viewInsets: const EdgeInsets.only(bottom: 250),
                  ),
                  child: SxxwSheet(
                    title: '较长标题与输入区域',
                    content: Column(
                      children: [
                        const SxxwInput(label: '内容'),
                        Text('可以滚动的内容。' * 100),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => handle.dismiss(),
                        child: const Text('取消'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(SxxwSheet)).height,
        lessThanOrEqualTo(410),
      );
      handle.dismiss();
      await tester.pumpAndSettle();
    },
  );
}
