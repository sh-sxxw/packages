import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_theme_catalog/main.dart';

void main() {
  testWidgets('catalog switches appearance without losing host input', (
    tester,
  ) async {
    await tester.pumpWidget(const ThemeCatalog());
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('preserved-input'));
    await tester.enterText(input, '主题切换保留文字');
    await tester.tap(find.text('亮色'));
    await tester.pumpAndSettle();
    expect(find.text('主题切换保留文字'), findsOneWidget);
    expect(Theme.of(tester.element(input)).brightness, Brightness.light);
    await tester.tap(find.text('黑色'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(input)).brightness, Brightness.dark);
    expect(find.text('主题切换保留文字'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
