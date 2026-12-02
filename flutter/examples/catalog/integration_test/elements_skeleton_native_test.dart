import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets(
    'native standalone shimmer changes pixels then freezes on Reduce Motion and unloads',
    (tester) async {
      final key = GlobalKey<_SkeletonSceneState>();
      await tester.pumpWidget(_SkeletonScene(key: key));
      await tester.pump(const Duration(milliseconds: 150));
      Future<List<int>> pixels() async {
        final render =
            key.currentState!.boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 1);
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        image.dispose();
        return data!.buffer.asUint8List().toList();
      }

      final first = await pixels();
      await tester.pump(const Duration(milliseconds: 350));
      final second = await pixels();
      expect(listEquals(first, second), isFalse);
      await binding.takeScreenshot('motion-standalone-shimmer');
      key.currentState!.setReduced(true);
      await tester.pump();
      final reduced = await pixels();
      await tester.pump(const Duration(milliseconds: 350));
      expect(listEquals(reduced, await pixels()), isTrue);
      await binding.takeScreenshot('motion-standalone-static');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
      binding.reportData = <String, dynamic>{
        ...binding.reportData ?? {},
        'standaloneSkeleton': {
          'periodMilliseconds': 1400,
          'nativeRasterChangesWhileAnimated': true,
          'nativeRasterStableAfterReduction': true,
          'unloadedWithoutException': true,
        },
      };
    },
  );
}

class _SkeletonScene extends StatefulWidget {
  const _SkeletonScene({super.key});
  @override
  State<_SkeletonScene> createState() => _SkeletonSceneState();
}

class _SkeletonSceneState extends State<_SkeletonScene> {
  final boundary = GlobalKey();
  final theme = SxxwThemeController(fontFamily: 'CatalogNotoSansSC');
  bool reduced = false;
  void setReduced(bool value) => setState(() => reduced = value);
  @override
  void dispose() {
    theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: theme.lightTheme,
    home: Scaffold(
      appBar: AppBar(title: const Text('独立骨架动效')),
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(reduced ? '减弱动画：静态' : '1400ms 独立扫光'),
              const SizedBox(height: 24),
              RepaintBoundary(
                key: boundary,
                child: const SxxwSkeleton(width: 260, height: 36),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
