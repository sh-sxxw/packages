import 'package:flutter/material.dart';

import 'colors.dart';
import 'controller.dart';
import 'foundations.dart';

/// The host creates and disposes the controller. Place this above the builder
/// that binds MaterialApp's theme/darkTheme/themeMode. Nested scopes are isolated.
class SxxwThemeScope extends InheritedNotifier<SxxwThemeController> {
  const SxxwThemeScope({
    super.key,
    required SxxwThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static SxxwThemeController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SxxwThemeScope>()?.notifier;

  static SxxwThemeController of(BuildContext context) =>
      maybeOf(context) ??
      (throw FlutterError('No SxxwThemeScope above this context'));
}

extension SxxwThemeContext on BuildContext {
  SxxwColors get sxxwColors => SxxwColors.of(this);
  SxxwComponentColors get sxxwComponents => SxxwComponentColors.of(this);
  SxxwSemanticColors get sxxwSemantic => SxxwSemanticColors.of(this);
  SxxwFoundations get sxxwFoundations => SxxwFoundations.of(this);
}
