import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

void main() {
  test('reentrant listeners preserve mutation order in persistence', () async {
    final store = FakeStorage();
    final controller = SxxwThemeController(storage: store);
    var redirected = false;
    controller.addListener(() {
      if (!redirected && controller.mode == ThemeMode.light) {
        redirected = true;
        unawaited(controller.setMode(ThemeMode.dark));
      }
    });
    await controller.setMode(ThemeMode.light);
    await controller.flush();
    expect(controller.mode, ThemeMode.dark);
    expect(store.saved.map((s) => s['mode']), ['light', 'dark']);
    controller.dispose();
  });

  test(
    'restore waits for writes already accepted before reading storage',
    () async {
      final store = DelayedMemoryStorage();
      addTearDown(() {
        if (!store.gate.isCompleted) store.gate.complete();
      });
      final controller = SxxwThemeController(storage: store);
      final write = controller.setMode(ThemeMode.dark);
      final read = controller.restore();
      await Future<void>.delayed(Duration.zero);
      expect(store.reads, 0);
      store.gate.complete();
      await Future.wait([write, read]);
      expect(store.reads, 1);
      expect(controller.mode, ThemeMode.dark);
      controller.dispose();
    },
  );

  test(
    'slow coalesced restore loses to even an identical user action',
    () async {
      final store = FakeStorage();
      final controller = SxxwThemeController(storage: store);
      final read = controller.restore();
      expect(identical(read, controller.restore()), isTrue);
      expect(controller.isRestoring, isTrue);
    // Start the disk read first so this exercises a genuinely late IO result,
    // rather than the pre-read revision guard that avoids unnecessary IO.
    await Future<void>.delayed(Duration.zero);
      await controller.setMode(ThemeMode.system);
      store.loaded.complete(SxxwThemeSettings(mode: ThemeMode.dark).toJson());
      await read;
      expect(store.reads, 1);
      expect(controller.mode, ThemeMode.system);
      expect(controller.isRestoring, isFalse);
      controller.dispose();
    },
  );

  test(
    'writes are FIFO, UI is immediate and accepted writes survive dispose',
    () async {
      final firstWrite = Completer<void>();
      final store = FakeStorage(firstWrite: firstWrite);
      final controller = SxxwThemeController(storage: store);
      var notifications = 0;
      controller.addListener(() => notifications++);
      final a = controller.setMode(ThemeMode.light);
      final b = controller.setMode(ThemeMode.dark);
      expect(controller.mode, ThemeMode.dark);
      await Future<void>.delayed(Duration.zero);
      expect(store.saved.map((s) => s['mode']), ['light']);
      controller.dispose();
      final countAtDispose = notifications;
      firstWrite.complete();
      await Future.wait([a, b, controller.flush()]);
      expect(store.saved.map((s) => s['mode']), ['light', 'dark']);
      expect(notifications, countAtDispose);
      expect(() => controller.setMode(ThemeMode.light), throwsStateError);
      expect(controller.restore, throwsStateError);
      expect(controller.persist, throwsStateError);
    },
  );

  test(
    'storage failures keep UI and a later persist retries successfully',
    () async {
      final store = FakeStorage(failNext: true);
      final controller = SxxwThemeController(storage: store);
      await controller.setMode(ThemeMode.dark);
      expect(controller.mode, ThemeMode.dark);
      expect(controller.lastError, isA<StateError>());
      await controller.persist();
      expect(controller.lastError, isNull);
      expect(store.saved.length, 2);
      controller.dispose();
    },
  );

  test(
    'damaged restore preserves initial values and dispose ignores late read',
    () async {
      final store = FakeStorage();
      final initial = SxxwThemeSettings(mode: ThemeMode.light);
      final controller = SxxwThemeController(storage: store, initial: initial);
      final read = controller.restore();
      store.loaded.complete({'version': 99, 'mode': 'dark'});
      await read;
      expect(controller.settings, initial);
      expect(controller.lastError, isFormatException);
      controller.dispose();
      final lateStore = FakeStorage();
      final lateController = SxxwThemeController(storage: lateStore);
      var notifications = 0;
      lateController.addListener(() => notifications++);
      final lateRead = lateController.restore();
      lateController.dispose();
      lateStore.loaded.complete(
        SxxwThemeSettings(mode: ThemeMode.dark).toJson(),
      );
      await lateRead;
      expect(notifications, 1);
      expect(lateController.mode, ThemeMode.system);
    },
  );

  test(
    'single-key reset inherits, full reset restores initial and instances isolate',
    () async {
      final initial = SxxwThemeSettings(
        mode: ThemeMode.light,
        brandColor: const Color(0xff336699),
      );
      final a = SxxwThemeController(initial: initial);
      final b = SxxwThemeController();
      await a.setColor(
        Brightness.light,
        SxxwColorToken.backgroundPage,
        Colors.pink,
      );
      expect(a.lightTheme.scaffoldBackgroundColor, Colors.pink);
      expect(b.lightTheme.scaffoldBackgroundColor, const Color(0xfff4f5f8));
      await a.setColor(Brightness.light, SxxwColorToken.backgroundPage, null);
      expect(
        a.lightTheme.scaffoldBackgroundColor,
        b.lightTheme.scaffoldBackgroundColor,
      );
      await a.setComponentColor(
        Brightness.light,
        SxxwComponentColorToken.inputFill,
        Colors.amber,
      );
      await a.setScalar('radius.input', 10);
      expect(a.lightTheme.inputDecorationTheme.fillColor, Colors.amber);
      expect(
        (a.lightTheme.inputDecorationTheme.border as OutlineInputBorder)
            .borderRadius,
        BorderRadius.circular(10),
      );
      await a.setBrandColor(Colors.purple);
      await a.setMode(ThemeMode.dark);
      await a.reset();
      expect(a.settings, initial);
      expect(a.lightTheme.colorScheme.primary, const Color(0xff336699));
      a.dispose();
      b.dispose();
    },
  );
}

class FakeStorage implements SxxwThemeStorage {
  FakeStorage({this.firstWrite, this.failNext = false});
  final loaded = Completer<Map<String, Object?>?>();
  final Completer<void>? firstWrite;
  final saved = <Map<String, Object?>>[];
  int reads = 0;
  bool failNext;
  @override
  Future<Map<String, Object?>?> load() {
    reads++;
    return loaded.future;
  }

  @override
  Future<void> save(Map<String, Object?> preferences) async {
    saved.add(preferences);
    if (saved.length == 1 && firstWrite != null) await firstWrite!.future;
    if (failNext) {
      failNext = false;
      throw StateError('storage unavailable');
    }
  }
}

class DelayedMemoryStorage implements SxxwThemeStorage {
  final gate = Completer<void>();
  Map<String, Object?> value = SxxwThemeSettings(
    mode: ThemeMode.light,
  ).toJson();
  int reads = 0;
  @override
  Future<Map<String, Object?>?> load() async {
    reads++;
    return value;
  }

  @override
  Future<void> save(Map<String, Object?> preferences) async {
    await gate.future;
    value = preferences;
  }
}
