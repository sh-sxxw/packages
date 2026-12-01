import 'dart:async';

import 'package:flutter/material.dart';

import 'generated/token_data.dart';
import 'settings.dart';
import 'theme.dart';

/// save must complete only when that snapshot has actually been saved. Each
/// controller serializes its own writes; sharing a key requires host coordination.
abstract interface class SxxwThemeStorage {
  Future<Map<String, Object?>?> load();
  Future<void> save(Map<String, Object?> preferences);
}

/// Host-owned settings. Mutations update UI synchronously and return their FIFO
/// save completion. Storage failures are observable, do not roll back UI, and
/// do not poison later writes. Disposing stops notifications, not accepted IO.
class SxxwThemeController extends ChangeNotifier {
  SxxwThemeController({
    SxxwThemeSettings? initial,
    this.storage,
    this.fontFamily,
    this.builder,
  }) : _initial = initial ?? SxxwThemeSettings(),
       _settings = initial ?? SxxwThemeSettings();

  final SxxwThemeStorage? storage;
  final String? fontFamily;
  final ThemeData Function(ThemeData theme)? builder;
  final SxxwThemeSettings _initial;
  SxxwThemeSettings _settings;
  Future<void> _writes = Future<void>.value();
  Future<void>? _restore;
  int _revision = 0;
  bool _disposed = false;
  bool _isRestoring = false;
  Object? _lastError;
  ThemeData? _light, _dark;

  SxxwThemeSettings get settings => _settings;
  ThemeMode get mode => _settings.mode;
  bool get isRestoring => _isRestoring;
  Object? get lastError => _lastError;
  ThemeData get lightTheme => _light ??= SxxwTheme.build(
    Brightness.light,
    settings: _settings,
    fontFamily: fontFamily,
    builder: builder,
  );
  ThemeData get darkTheme => _dark ??= SxxwTheme.build(
    Brightness.dark,
    settings: _settings,
    fontFamily: fontFamily,
    builder: builder,
  );

  void _checkAlive() {
    if (_disposed) throw StateError('Theme controller has been disposed');
  }

  Future<void> update(SxxwThemeSettings next) {
    _checkAlive();
    _revision++; // Even selecting the current value wins over a pending restore.
    _settings = next;
    _light = _dark = null;
    // Reserve this write before listeners can synchronously enqueue a newer one.
    final saved = _enqueue(next);
    notifyListeners();
    return saved;
  }

  Future<void> setMode(ThemeMode value) =>
      update(_settings.copyWith(mode: value));
  Future<void> setBrandColor(Color? value) {
    _checkAlive();
    return update(
      _settings.copyWith(brandColor: value, clearBrandColor: value == null),
    );
  }

  Future<void> setColor(
    Brightness brightness,
    SxxwColorToken token,
    Color? value,
  ) {
    _checkAlive();
    final dark = brightness == Brightness.dark;
    final colors = _replace(
      dark ? _settings.darkColors : _settings.lightColors,
      token,
      value,
    );
    return update(
      dark
          ? _settings.copyWith(darkColors: colors)
          : _settings.copyWith(lightColors: colors),
    );
  }

  Future<void> setComponentColor(
    Brightness brightness,
    SxxwComponentColorToken token,
    Color? value,
  ) {
    _checkAlive();
    final dark = brightness == Brightness.dark;
    final colors = _replace(
      dark ? _settings.darkComponents : _settings.lightComponents,
      token,
      value,
    );
    return update(
      dark
          ? _settings.copyWith(darkComponents: colors)
          : _settings.copyWith(lightComponents: colors),
    );
  }

  Future<void> setSemanticColor(
    Brightness brightness,
    String role,
    Color? value,
  ) {
    _checkAlive();
    if (!SxxwTokenData.lightSemanticColors.containsKey(role))
      throw ArgumentError.value(role, 'role');
    final dark = brightness == Brightness.dark;
    final colors = _replace(
      dark ? _settings.darkSemantic : _settings.lightSemantic,
      role,
      value,
    );
    return update(
      dark
          ? _settings.copyWith(darkSemantic: colors)
          : _settings.copyWith(lightSemantic: colors),
    );
  }

  Future<void> setScalar(String key, double? value) {
    _checkAlive();
    if (!SxxwTokenData.scalars.containsKey(key))
      throw ArgumentError.value(key, 'key');
    return update(
      _settings.copyWith(scalars: _replace(_settings.scalars, key, value)),
    );
  }

  Future<void> reset() => update(_initial);

  Future<void> persist() {
    _checkAlive();
    return _enqueue(_settings);
  }

  /// Waits for writes accepted before this call, also usable after dispose.
  Future<void> flush() => _writes;

  Future<void> _enqueue(SxxwThemeSettings snapshot) {
    final target = storage;
    if (target == null) return Future<void>.value();
    final json = snapshot.toJson();
    _writes = _writes.then((_) async {
      try {
        await target.save(json);
        if (!_disposed) _lastError = null;
      } catch (error) {
        if (!_disposed) _lastError = error;
      }
      if (!_disposed) notifyListeners();
    });
    return _writes;
  }

  Future<void> restore() {
    _checkAlive();
    if (_restore != null) return _restore!;
    final target = storage;
    if (target == null) return Future<void>.value();
    final revision = _revision;
    // A restore invoked after a mutation must not read pre-mutation storage.
    // Capture only writes already accepted; subsequent user actions invalidate
    // the revision and must not be blocked by a new disk read.
    final beforeRead = _writes;
    _isRestoring = true;
    final done = Completer<void>();
    _restore = done.future;
    notifyListeners();
    unawaited(
      Future<void>(() async {
        try {
          await beforeRead;
          if (_disposed || _revision != revision) return;
          final json = await target.load();
          if (_disposed || _revision != revision) return;
          if (json != null) {
            final loaded = SxxwThemeSettings.fromJson(json);
            _settings = loaded;
            _light = _dark = null;
          }
          _lastError = null;
        } catch (error) {
          if (!_disposed && _revision == revision) _lastError = error;
        } finally {
          _restore = null;
          if (!_disposed) {
            _isRestoring = false;
            notifyListeners();
          }
          done.complete();
        }
      }),
    );
    return done.future;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}

Map<K, V> _replace<K, V>(Map<K, V> map, K key, V? value) {
  final next = {...map};
  if (value == null) {
    next.remove(key);
  } else {
    next[key] = value;
  }
  return next;
}
