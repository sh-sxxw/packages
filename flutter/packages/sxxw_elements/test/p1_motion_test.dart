import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

Widget frame(Widget child, {bool reduced = false}) => MaterialApp(
  theme: SxxwTheme.lightTheme,
  themeAnimationDuration: Duration.zero,
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Center(child: child),
    ),
  ),
);
Future<(List<int>, Size)> raster(
  WidgetTester tester,
  GlobalKey key, {
  double pixelRatio = 1,
}) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final pixels = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    image.dispose();
    return (data!.buffer.asUint8List().toList(), size);
  });
  return pixels!;
}

List<int> pixel((List<int>, Size) image, int x, int y) {
  final offset = (y * image.$2.width.round() + x) * 4;
  return image.$1.sublist(offset, offset + 4);
}

double thumbCenter((List<int>, Size) image) {
  var sum = 0, count = 0;
  for (var x = 0; x < image.$2.width.round(); x++) {
    final color = pixel(image, x, 14);
    if (color[0] < 150 && color[1] < 150 && color[2] < 150 && color[3] == 255) {
      sum += x;
      count++;
    }
  }
  expect(count, greaterThan(0));
  return sum / count;
}

int progressWidth((List<int>, Size) image, List<int> color) {
  var count = 0;
  for (var x = 0; x < image.$2.width.round(); x++) {
    if (pixel(image, x, 2).join(',') == color.join(',')) count++;
  }
  return count;
}

Rect? magentaBounds((List<int>, Size) image) {
  var minX = image.$2.width, minY = image.$2.height, maxX = -1.0, maxY = -1.0;
  final width = image.$2.width.round();
  for (var i = 0; i < image.$1.length; i += 4) {
    final b = image.$1;
    if (b[i] > 240 && b[i + 1] < 200 && b[i + 2] > 240 && b[i + 3] == 255) {
      final index = i ~/ 4,
          x = (index % width).toDouble(),
          y = (index ~/ width).toDouble();
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  return maxX < 0 ? null : Rect.fromLTRB(minX, minY, maxX + 1, maxY + 1);
}

void main() {
  testWidgets(
    'slider programmatic160ms transition presents an actual intermediate thumb',
    (tester) async {
      var value = 0.0;
      late StateSetter update;
      final key = GlobalKey();
      await tester.pumpWidget(
        frame(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 300,
                  child: SxxwSlider(
                    value: value,
                    min: 0,
                    max: 10,
                    showTicks: false,
                    onChanged: (_) {},
                  ),
                ),
              );
            },
          ),
        ),
      );
      final before = thumbCenter(await raster(tester, key));
      update(() => value = 10);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final middle = thumbCenter(await raster(tester, key));
      await tester.pump(const Duration(milliseconds: 110));
      final after = thumbCenter(await raster(tester, key));
      expect(before, closeTo(12, 1.5));
      expect(after, closeTo(288, 1.5));
      expect(middle, greaterThan(before + 10));
      expect(middle, lessThan(after - 5));
    },
  );
  testWidgets(
    'determinate progress raster grows through intermediate width and reduction snaps',
    (tester) async {
      var value = .1, reduced = false;
      late StateSetter update;
      final key = GlobalKey();
      await tester.pumpWidget(
        frame(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(disableAnimations: reduced),
                child: RepaintBoundary(
                  key: key,
                  child: SizedBox(
                    width: 200,
                    child: SxxwLinearProgress(value: value),
                  ),
                ),
              );
            },
          ),
        ),
      );
      final first = await raster(tester, key),
          color = pixel(first, 3, 2),
          start = progressWidth(first, color);
      update(() => value = .9);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final mid = progressWidth(await raster(tester, key), color);
      await tester.pump(const Duration(milliseconds: 110));
      final end = progressWidth(await raster(tester, key), color);
      expect(mid, greaterThan(start + 5));
      expect(mid, lessThan(end - 5));
      update(() {
        value = .2;
        reduced = true;
      });
      await tester.pump();
      final snapped = progressWidth(await raster(tester, key), color);
      expect(snapped, closeTo(40, 3));
      await tester.pump(const Duration(milliseconds: 500));
      expect(progressWidth(await raster(tester, key), color), snapped);
    },
  );
  testWidgets(
    'mixed checkbox paints an interpolated mark and settles to the horizontal stroke',
    (tester) async {
      var value = SxxwCheckState.checked;
      late StateSetter update;
      final key = GlobalKey();
      await tester.pumpWidget(
        frame(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 100,
                  height: 48,
                  child: SxxwMixedCheckbox(
                    value: value,
                    label: 'Toggle',
                    onChanged: (_) {},
                  ),
                ),
              );
            },
          ),
        ),
      );
      final first = await raster(tester, key, pixelRatio: 2);
      update(() => value = SxxwCheckState.mixed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final middle = await raster(tester, key, pixelRatio: 2);
      await tester.pump(const Duration(milliseconds: 140));
      final last = await raster(tester, key, pixelRatio: 2);
      expect(middle.$1, isNot(equals(first.$1)));
      expect(middle.$1, isNot(equals(last.$1)));
      var horizontal = 0, above = 0;
      // At 1× the 1.6pt stroke only partially covers both pixel rows.
      for (var x = 18; x <= 30; x++) {
        final row = pixel(last, x, 48), top = pixel(last, x, 42);
        if (row[0] > 220 && row[1] > 220 && row[2] > 220) horizontal++;
        if (top[0] > 220 && top[1] > 220 && top[2] > 220) above++;
      }
      expect(horizontal, greaterThanOrEqualTo(12));
      expect(above, 0);
    },
  );
  testWidgets(
    'date popup paints a scaled intermediate surface and delivers only after exit',
    (tester) async {
      final key = GlobalKey(), controller = SxxwPopupController<int>();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: frame(
            SxxwPopup<int>(
              controller: controller,
              animation: SxxwPopupAnimation.date,
              child: const Text('Open'),
              content: const SizedBox(
                width: 100,
                height: 100,
                child: ColoredBox(color: Color(0xffff00ff)),
              ),
            ),
          ),
        ),
      );
      var completed = false;
      final result = controller.show().then((value) {
        completed = true;
        return value;
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final mid = magentaBounds(await raster(tester, key));
      await tester.pump(const Duration(milliseconds: 100));
      final end = magentaBounds(await raster(tester, key));
      expect(mid, isNotNull);
      expect(end, isNotNull);
      expect(mid!.width, lessThan(end!.width));
      controller.confirm(7);
      await tester.pump(const Duration(milliseconds: 50));
      expect(completed, isFalse);
      await tester.pumpAndSettle();
      expect((await result).value, 7);
      expect(magentaBounds(await raster(tester, key)), isNull);
    },
  );
}
