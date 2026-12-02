import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Future<List<int>> pixels(WidgetTester tester, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  return tester
      .runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1);
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        image.dispose();
        return data!.buffer.asUint8List().toList();
      })
      .then((value) => value!);
}

int countColor(List<int> bytes, List<int> rgb) {
  var count = 0;
  for (var i = 0; i < bytes.length; i += 4) {
    if (bytes[i] == rgb[0] &&
        bytes[i + 1] == rgb[1] &&
        bytes[i + 2] == rgb[2] &&
        bytes[i + 3] == 255)
      count++;
  }
  return count;
}

void main() {
  testWidgets('warning label raster uses the reference light/dark foreground', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: SxxwTheme.build(brightness),
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: const SizedBox(
                  width: 140,
                  height: 60,
                  child: Center(
                    child: SxxwBadge(
                      label: 'WARNING',
                      tone: SxxwStatusTone.warning,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      final bytes = await pixels(tester, key);
      expect(
        countColor(
          bytes,
          brightness == Brightness.light ? [179, 137, 13] : [254, 215, 2],
        ),
        greaterThan(20),
      );
    }
  });

  testWidgets(
    'loading glyph inherits resolved button foreground instead of brand background',
    (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: SxxwTheme.lightTheme,
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: key,
                child: const SxxwButton(
                  onPressed: null,
                  loading: true,
                  style: ButtonStyle(
                    foregroundColor: WidgetStatePropertyAll(Colors.red),
                  ),
                  child: Text('save'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .color,
        Colors.red,
      );
      final bytes = await pixels(tester, key);
      expect(countColor(bytes, [244, 67, 54]), greaterThan(0));
    },
  );
}
