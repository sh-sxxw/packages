import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final report = <String, dynamic>{};
  binding.reportData = report;

  testWidgets(
    'native engine selection motion redirects and Reduce Motion reaches static targets',
    (tester) async {
      final key = GlobalKey<_MotionSceneState>();
      await tester.pumpWidget(_MotionScene(key: key));
      await tester.pump(const Duration(milliseconds: 350));
      final thumb = find.byKey(const ValueKey('sxxw-switch-thumb'));
      final off = tester.getTopLeft(thumb).dx;
      await tester.tap(find.text('切换选择'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      final sampledX = tester.getTopLeft(thumb).dx,
          sampledWidth = tester.getSize(thumb).width;
      expect(sampledX, greaterThan(off));
      expect(sampledWidth, greaterThan(18));
      final scale = tester
          .widget<Transform>(find.byKey(const ValueKey('sxxw-checkbox-scale')))
          .transform
          .storage[0];
      expect(scale, greaterThan(1));
      // Screenshot collection itself takes time; sampled geometry is separately
      // recorded and is not described as the timestamp of the resulting PNG.
      await binding.takeScreenshot('motion-selection-scene');
      await tester.tap(find.text('切换选择'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      key.currentState!.setReduced(true);
      await tester.pump();
      expect(tester.getTopLeft(thumb).dx, closeTo(off, .1));
      expect(tester.getSize(thumb).width, 18);
      expect(
        tester
            .widget<Transform>(
              find.byKey(const ValueKey('sxxw-checkbox-scale')),
            )
            .transform
            .storage[0],
        1,
      );
      await binding.takeScreenshot('motion-selection-reduced');
      report['selectionMotion'] = {
        'intermediateThumbX': sampledX,
        'offThumbX': off,
        'intermediateThumbWidth': sampledWidth,
        'intermediateCheckboxScale': scale,
        'reducedWidth': 18,
        'reducedScale': 1,
        'screenshotTiming':
            'Geometry sampled before screenshot collection; PNG is a scene capture, not a precise 35ms frame.',
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'native shimmer and ready fade retain the same content instance',
    (tester) async {
      final key = GlobalKey<_MotionSceneState>();
      await tester.pumpWidget(_MotionScene(key: key));
      await tester.pump(const Duration(milliseconds: 350));
      final content = key.currentState!.contentKey.currentContext;
      await binding.takeScreenshot('motion-skeleton-loading');
      await tester.tap(find.text('显示内容'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      final alpha = tester
          .widget<Opacity>(
            find.byKey(const ValueKey('sxxw-skeleton-content-opacity')),
          )
          .opacity;
      expect(alpha, allOf(greaterThan(0), lessThan(1)));
      expect(key.currentState!.contentKey.currentContext, same(content));
      await tester.pump(const Duration(milliseconds: 220));
      await binding.takeScreenshot('motion-skeleton-ready');
      await tester.tap(find.text('内容计数 0'));
      await tester.pump();
      await tester.tap(find.text('显示骨架'));
      await tester.pump();
      await tester.tap(find.text('显示内容'));
      await tester.pump(const Duration(milliseconds: 220));
      expect(find.text('内容计数 1'), findsOneWidget);
      expect(key.currentState!.contentKey.currentContext, same(content));
      report['skeletonMotion'] = {
        'intermediateReadyOpacity': alpha,
        'sameContentInstance': true,
        'counterRetained': 1,
        'shimmerClockMilliseconds': 1400,
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'native entering panel reverses on back and result waits for content disposal',
    (tester) async {
      final key = GlobalKey<_MotionSceneState>();
      await tester.pumpWidget(_MotionScene(key: key));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('打开面板'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      final offset = tester
          .widget<FractionalTranslation>(
            find.byKey(const ValueKey('sxxw-presentation-offset')),
          )
          .translation
          .dy;
      expect(offset, allOf(greaterThan(0), lessThan(1)));
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(key.currentState!.delivered, isFalse);
      expect(key.currentState!.disposed, isFalse);
      await tester.pump(const Duration(milliseconds: 230));
      await tester.pump();
      expect(key.currentState!.delivered, isTrue);
      expect(key.currentState!.disposed, isTrue);
      expect(key.currentState!.answer, SxxwDismissReason.back);
      await binding.takeScreenshot('motion-panel-cancelled');
      report['presentationMotion'] = {
        'intermediateEnterOffset': offset,
        'interruptedByBack': true,
        'resultAfterContentDisposal': true,
        'result': 'back',
      };
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}

class _MotionScene extends StatefulWidget {
  const _MotionScene({super.key});
  @override
  State<_MotionScene> createState() => _MotionSceneState();
}

class _MotionSceneState extends State<_MotionScene> {
  final theme = SxxwThemeController(fontFamily: 'CatalogNotoSansSC');
  final contentKey = GlobalKey();
  bool selected = false,
      reduced = false,
      loading = true,
      delivered = false,
      disposed = false;
  int count = 0;
  SxxwDismissReason? answer;
  void setReduced(bool value) => setState(() => reduced = value);
  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: theme.lightTheme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    home: Builder(
      builder: (context) => Scaffold(
        appBar: AppBar(title: const Text('Elements 动效验证')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            SxxwCheckbox(
              value: selected,
              label: '勾形与弹跳',
              onChanged: (v) => setState(() => selected = v),
            ),
            SxxwSwitch(
              value: selected,
              semanticLabel: '弹簧与挤压',
              onChanged: (v) => setState(() => selected = v),
            ),
            SxxwSegmented<int>(
              options: const [
                SxxwOption(value: 0, label: '第一项'),
                SxxwOption(value: 1, label: '第二个选项'),
                SxxwOption(value: 2, label: '第三项'),
              ],
              value: selected ? 1 : 0,
              onChanged: (v) => setState(() => selected = v != 0),
            ),
            SxxwButton(
              onPressed: () => setState(() => selected = !selected),
              child: const Text('切换选择'),
            ),
            Text(reduced ? '减弱动画：已开启' : '减弱动画：未开启'),
            const SizedBox(height: 24),
            SxxwButton(
              onPressed: () => setState(() => loading = !loading),
              child: Text(loading ? '显示内容' : '显示骨架'),
            ),
            const SizedBox(height: 16),
            SxxwSkeletonView(
              loading: loading,
              skeleton: const SizedBox(
                height: 100,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SxxwSkeleton(height: 28),
                    SizedBox(height: 12),
                    SxxwSkeleton(),
                    SizedBox(height: 8),
                    SxxwSkeleton(width: 180),
                  ],
                ),
              ),
              child: SizedBox(
                key: contentKey,
                height: 100,
                child: SxxwButton(
                  variant: SxxwButtonVariant.tonal,
                  onPressed: () => setState(() => count++),
                  child: Text('内容计数 $count'),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SxxwButton(
              onPressed: () async {
                final result = await showSxxwSheet<void>(
                  context: context,
                  builder: (_, handle) => SxxwSheet(
                    title: '面板动效',
                    content: _DisposeNotice(onDispose: () => disposed = true),
                    actions: [
                      SxxwButton(
                        onPressed: () => handle.dismiss(),
                        child: const Text('关闭'),
                      ),
                    ],
                  ),
                );
                if (mounted)
                  setState(() {
                    delivered = true;
                    answer = result.reason;
                  });
              },
              child: const Text('打开面板'),
            ),
            Text(delivered ? '关闭结果：${answer?.name}，内容已释放：$disposed' : '等待打开面板'),
          ],
        ),
      ),
    ),
  );
}

class _DisposeNotice extends StatefulWidget {
  const _DisposeNotice({required this.onDispose});
  final VoidCallback onDispose;
  @override
  State<_DisposeNotice> createState() => _DisposeNoticeState();
}

class _DisposeNoticeState extends State<_DisposeNotice> {
  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Text('入场时返回，也会等待退出后交付结果。'),
  );
}
