import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';
import 'package:sxxw_theme_catalog/elements_catalog.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    'native menu retains typed selection while open theme changes update its panel',
    (tester) async {
      await tester.pumpWidget(
        const ElementsCatalog(
          key: ValueKey('menu-flow'),
          initialComponent: 'menu',
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final trigger = find.byTooltip('选择类型');
      await tester.ensureVisible(trigger);
      await tester.pump();
      await tester.tap(trigger);
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(MenuItemButton), findsNWidgets(3));
      final scope = SxxwThemeScope.of(tester.element(trigger));
      await scope.setMode(ThemeMode.dark);
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        Theme.of(tester.element(find.text('收藏'))).brightness,
        Brightness.dark,
      );
      await binding.takeScreenshot('elements-menu-dark-open');
      await tester.tap(find.text('收藏'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('选择：saved'), findsOneWidget);
      await tester.tap(trigger);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.text('选择：saved'), findsOneWidget);
      binding.reportData ??= <String, dynamic>{};
      binding.reportData!['nativeMenu'] = {
        'typedSelection': true,
        'cancelPreservesSelection': true,
        'openPanelThemeUpdated': true,
      };
    },
  );

  testWidgets('all P0 component pages render in the native engine', (
    tester,
  ) async {
    const ids = [
      'button',
      'icon-button',
      'input',
      'search',
      'secure',
      'checkbox',
      'switch',
      'segmented',
      'card',
      'badge',
      'divider',
      'state',
      'skeleton',
      'progress',
      'dialog',
      'sheet',
      'menu',
      'app-bar',
      'tab-bar',
      'overlay',
    ];
    for (final id in ids) {
      await tester.pumpWidget(
        ElementsCatalog(key: ValueKey(id), initialComponent: id),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(
        find.byKey(const ValueKey('elements-component-list')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull, reason: id);
      if (['button', 'switch', 'segmented', 'dialog', 'overlay'].contains(id)) {
        await binding.takeScreenshot('elements-$id-light');
      }
    }
    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['nativePages'] = ids;
    binding.reportData!['inputScope'] =
        'Framework editing injection below; independent XCUITest checks the iOS keyboard.';
  });

  testWidgets(
    'elements input and secure editing survive style and host updates',
    (tester) async {
      await tester.pumpWidget(
        const ElementsCatalog(
          key: ValueKey('editing'),
          initialComponent: 'input',
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final input = find.descendant(
        of: find.byKey(const ValueKey('element-input')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(input);
      await tester.pump();
      await tester.tap(input);
      await tester.enterText(input, '中文控件保留123');
      final field = tester.widget<TextField>(input);
      field.controller!.selection = const TextSelection(
        baseOffset: 2,
        extentOffset: 6,
      );
      final before = field.controller!.value;
      await tester.tap(find.byKey(const ValueKey('element-theme-toggle')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        tester.widget<TextField>(input).controller,
        same(field.controller),
      );
      expect(field.controller!.value, before);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(Theme.of(tester.element(input)).brightness, Brightness.dark);
      await binding.takeScreenshot('elements-input-dark-focused');
      field.focusNode!.unfocus();
      await tester.pump(const Duration(milliseconds: 250));
      await binding.takeScreenshot('elements-input-dark');
      binding.reportData!['nativeInput'] = {
        'text': field.controller!.text,
        'selectionBase': before.selection.baseOffset,
        'selectionExtent': before.selection.extentOffset,
        'focusRetainedDuringThemeChange': true,
      };

      await tester.pumpWidget(
        const ElementsCatalog(
          key: ValueKey('secure'),
          initialComponent: 'secure',
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final secure = find.descendant(
        of: find.byKey(const ValueKey('element-secure')),
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(secure);
      await tester.pump();
      await tester.tap(secure);
      await tester.enterText(secure, '安全中文123');
      final secureField = tester.widget<TextField>(secure);
      secureField.controller!.selection = const TextSelection(
        baseOffset: 1,
        extentOffset: 4,
      );
      final editing = secureField.controller!.value;
      await tester.tap(find.byTooltip('显示安全文本'));
      await tester.pump();
      expect(tester.widget<TextField>(secure).obscureText, isFalse);
      expect(secureField.controller!.value, editing);
      expect(secureField.focusNode!.hasFocus, isTrue);
      binding.reportData!['nativeSecure'] = {
        'text': secureField.controller!.text,
        'selectionAndFocusRetained': true,
      };
    },
  );

  testWidgets(
    'elements native dialog cancellation and confirmation remain distinct',
    (tester) async {
      await tester.pumpWidget(
        const ElementsCatalog(
          key: ValueKey('dialogs'),
          initialComponent: 'dialog',
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final trigger = find.byKey(const ValueKey('element-open-dialog'));
      await tester.ensureVisible(trigger);
      await tester.pump();
      await tester.tap(trigger);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(SxxwDialog), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('已取消'), findsOneWidget);
      await tester.tap(trigger);
      await tester.pump(const Duration(milliseconds: 300));
      await binding.takeScreenshot('elements-dialog-light');
      await tester.tap(find.text('确认'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('已确认'), findsOneWidget);
      expect(tester.takeException(), isNull);
      binding.reportData!['nativePresentation'] = {
        'cancelled': true,
        'confirmed': true,
        'closedAfterTransition': true,
      };
    },
  );
}
