import 'package:flutter/material.dart';

enum SxxwButtonVariant { filled, tonal, outlined, text }

/// Visual recipes. The independent interaction target remains at least 48 px.
enum SxxwControlSize {
  xs(28, 8, 12, 4, 12),
  small(32, 12, 12, 4, 12),
  medium(36, 12, 14, 8, 14),
  large(40, 16, 14, 8, 16),
  extraLarge(48, 20, 16, 12, 20);

  const SxxwControlSize(
    this.height,
    this.padding,
    this.fontSize,
    this.radius,
    this.iconSize,
  );
  final double height, padding, fontSize, radius, iconSize;
}

enum SxxwStatusTone { info, success, warning, error }

/// Host style overrides for elements, separate from native Material defaults.
/// Local widget styles win; unset fields continue through to component tokens.
@immutable
class SxxwElementsTheme extends ThemeExtension<SxxwElementsTheme> {
  const SxxwElementsTheme({
    this.filledButton,
    this.tonalButton,
    this.outlinedButton,
    this.textButton,
    this.iconButton,
  });

  final ButtonStyle? filledButton, tonalButton, outlinedButton, textButton;
  final ButtonStyle? iconButton;

  ButtonStyle? button(SxxwButtonVariant variant) => switch (variant) {
    SxxwButtonVariant.filled => filledButton,
    SxxwButtonVariant.tonal => tonalButton,
    SxxwButtonVariant.outlined => outlinedButton,
    SxxwButtonVariant.text => textButton,
  };

  @override
  SxxwElementsTheme copyWith({
    ButtonStyle? filledButton,
    ButtonStyle? tonalButton,
    ButtonStyle? outlinedButton,
    ButtonStyle? textButton,
    ButtonStyle? iconButton,
  }) => SxxwElementsTheme(
    filledButton: filledButton ?? this.filledButton,
    tonalButton: tonalButton ?? this.tonalButton,
    outlinedButton: outlinedButton ?? this.outlinedButton,
    textButton: textButton ?? this.textButton,
    iconButton: iconButton ?? this.iconButton,
  );

  @override
  SxxwElementsTheme lerp(covariant SxxwElementsTheme? other, double t) =>
      other == null
      ? this
      : SxxwElementsTheme(
          filledButton: ButtonStyle.lerp(filledButton, other.filledButton, t),
          tonalButton: ButtonStyle.lerp(tonalButton, other.tonalButton, t),
          outlinedButton: ButtonStyle.lerp(
            outlinedButton,
            other.outlinedButton,
            t,
          ),
          textButton: ButtonStyle.lerp(textButton, other.textButton, t),
          iconButton: ButtonStyle.lerp(iconButton, other.iconButton, t),
        );
}

@immutable
class SxxwOption<T extends Object> {
  const SxxwOption({
    required this.value,
    required this.label,
    this.enabled = true,
    this.icon,
  });
  final T value;
  final String label;
  final bool enabled;
  final IconData? icon;
}

/// Runtime validation also runs in release builds.
List<SxxwOption<T>> validatedOptions<T extends Object>(
  List<SxxwOption<T>> options,
) {
  final values = <T>{};
  for (final option in options) {
    if (option.label.trim().isEmpty)
      throw ArgumentError('An option requires a semantic name');
    if (!values.add(option.value)) {
      throw ArgumentError.value(option.value, 'options', 'Duplicate value');
    }
  }
  return List.unmodifiable(options);
}
