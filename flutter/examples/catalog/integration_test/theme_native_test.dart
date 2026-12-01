import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sxxw_theme_catalog/main.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('native renderer maps bundled variable font weights', (
    tester,
  ) async {
    await tester.pumpWidget(const ThemeCatalog());
    await tester.pump(const Duration(milliseconds: 500));
    final regular = await _renderWeight(ui.FontWeight.w400);
    final medium = await _renderWeight(ui.FontWeight.w500);
    final axis400 = await _renderWeight(ui.FontWeight.w400, axis: 400);
    final axis500 = await _renderWeight(ui.FontWeight.w400, axis: 500);
    expect(regular.any((byte) => byte != 0), isTrue);
    expect(listEquals(regular, medium), isFalse);
    expect(listEquals(regular, axis400), isTrue);
    expect(listEquals(medium, axis500), isTrue);
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['fontWeights'] = <String, Object>{
      'regularMatchesExplicit400': true,
      'mediumMatchesExplicit500': true,
      'regularAndMediumPixelsDiffer': true,
    };
  });

  testWidgets('native mode changes preserve Chinese text selection and focus', (
    tester,
  ) async {
    await tester.pumpWidget(const ThemeCatalog());
    await tester.pump(const Duration(milliseconds: 500));
    await binding.takeScreenshot('native-initial-chinese');

    final input = find.byKey(const ValueKey('preserved-input'));
    await tester.ensureVisible(input);
    await tester.tap(input);
    await tester.enterText(input, '中文主题保留123');
    final field = tester.widget<TextField>(input);
    final controller = field.controller!;
    controller.selection = const TextSelection(baseOffset: 2, extentOffset: 6);
    await tester.pump(const Duration(milliseconds: 200));
    final before = controller.value;
    expect(field.focusNode!.hasFocus, isTrue);

    final checks = <Map<String, Object>>[];
    for (final mode in [ThemeMode.light, ThemeMode.dark, ThemeMode.system]) {
      final label = switch (mode) {
        ThemeMode.light => '亮色',
        ThemeMode.dark => '黑色',
        ThemeMode.system => '系统',
      };
      await tester.tap(find.text(label));
      // Bound the wait: the catalog contains a progress indicator.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final currentField = tester.widget<TextField>(input);
      final theme = Theme.of(tester.element(input));
      final expected = mode == ThemeMode.system
          ? binding.platformDispatcher.platformBrightness
          : mode == ThemeMode.light
          ? Brightness.light
          : Brightness.dark;
      expect(theme.brightness, expected);
      expect(
        theme.scaffoldBackgroundColor.toARGB32(),
        expected == Brightness.dark ? 0xff08080b : 0xfff4f5f8,
      );
      expect(identical(controller, currentField.controller), isTrue);
      expect(currentField.controller!.value, before);
      expect(currentField.focusNode!.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
      checks.add(<String, Object>{
        'mode': mode.name,
        'resolvedBrightness': expected.name,
        'backgroundARGB': theme.scaffoldBackgroundColor.toARGB32(),
        'text': controller.text,
        'selectionBase': controller.selection.baseOffset,
        'selectionExtent': controller.selection.extentOffset,
        'focus': currentField.focusNode!.hasFocus,
      });
      await binding.takeScreenshot('native-${mode.name}-focused');
    }
    field.focusNode!.unfocus();
    await tester.pump(const Duration(milliseconds: 350));
    await binding.takeScreenshot('native-system');
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['nativeChecks'] = checks;
    binding.reportData!['platform'] = defaultTargetPlatform.name;
    binding.reportData!['textEntryScope'] =
        'Framework editing-value injection in the native app; native keyboard '
        'input is checked separately with XCUITest.';
  });
}

Future<List<int>> _renderWeight(ui.FontWeight weight, {double? axis}) async {
  final builder =
      ui.ParagraphBuilder(
        ui.ParagraphStyle(fontFamily: 'CatalogNotoSansSC', fontSize: 40),
      )..pushStyle(
        ui.TextStyle(
          color: const ui.Color(0xffffffff),
          fontFamily: 'CatalogNotoSansSC',
          fontSize: 40,
          fontWeight: weight,
          fontVariations: axis == null
              ? null
              : [ui.FontVariation('wght', axis)],
        ),
      );
  builder.addText('主题清晰');
  final paragraph = builder.build()
    ..layout(const ui.ParagraphConstraints(width: 300));
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawParagraph(paragraph, ui.Offset.zero);
  final picture = recorder.endRecording();
  final image = await picture.toImage(300, 80);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  paragraph.dispose();
  return bytes!.buffer.asUint8List();
}
