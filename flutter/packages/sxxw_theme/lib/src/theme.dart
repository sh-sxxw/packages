import 'package:flutter/material.dart';

import 'colors.dart';
import 'foundations.dart';
import 'generated/token_data.dart';
import 'settings.dart';

/// Standard black/light themes. No seed algorithm, fonts, storage or global
/// system UI effects are introduced. A host builder runs last for native styles.
abstract final class SxxwTheme {
  static ThemeData get lightTheme => build(Brightness.light);
  static ThemeData get darkTheme => build(Brightness.dark);

  static ThemeData build(
    Brightness brightness, {
    SxxwThemeSettings? settings,
    String? fontFamily,
    ThemeData Function(ThemeData theme)? builder,
  }) => applyTo(
    ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
    ),
    settings: settings,
    builder: builder,
  );

  /// Maps the shared recipe onto an existing native theme, preserving host fonts
  /// and unrelated extensions. Use builder for explicit native-component styles.
  static ThemeData applyTo(
    ThemeData base, {
    SxxwThemeSettings? settings,
    ThemeData Function(ThemeData theme)? builder,
  }) {
    final prefs = settings ?? SxxwThemeSettings();
    final dark = base.brightness == Brightness.dark;
    final c = SxxwColors.standard(
      base.brightness,
      brand: prefs.brandColor,
      overrides: dark ? prefs.darkColors : prefs.lightColors,
    );
    final p = SxxwSemanticColors.resolve(
      base.brightness,
      c,
    ).copyWith(values: dark ? prefs.darkSemantic : prefs.lightSemantic);
    final cc = SxxwComponentColors.resolve(
      base.brightness,
      c,
    ).copyWith(values: dark ? prefs.darkComponents : prefs.lightComponents);
    final f = SxxwFoundations(overrides: prefs.scalars);
    Color color(SxxwColorToken token) => c[token];
    final primary = p['brand.normal'];
    final inverse = p['content.inverse'];
    final hover = color(SxxwColorToken.overlayHover);
    final tint = color(SxxwColorToken.brandDefaultOpacity);

    final scheme = ColorScheme(
      brightness: base.brightness,
      primary: primary,
      onPrimary: inverse,
      primaryContainer: tint,
      onPrimaryContainer: primary,
      secondary: color(SxxwColorToken.warningDefault),
      onSecondary: color(SxxwColorToken.contentOnBrandLoading),
      secondaryContainer: color(SxxwColorToken.warningDefaultOpacity),
      onSecondaryContainer: color(
        dark
            ? SxxwColorToken.warningDefault
            : SxxwColorToken.warningDefaultHover,
      ),
      tertiary: p['functional.green'],
      onTertiary: inverse,
      tertiaryContainer: color(SxxwColorToken.upPositiveOpacity),
      onTertiaryContainer: p['functional.green'],
      error: p['functional.red'],
      onError: inverse,
      errorContainer: color(SxxwColorToken.downNegativeOpacity),
      onErrorContainer: p['functional.red'],
      surface: p['container.primary'],
      onSurface: p['content.primary'],
      onSurfaceVariant: p['content.secondary'],
      surfaceDim: p['background.primary'],
      surfaceBright: color(SxxwColorToken.backgroundFloat),
      surfaceContainerLowest: p['container.primary'],
      surfaceContainerLow: p['container.primary2'],
      surfaceContainer: p['container.secondary'],
      surfaceContainerHigh: p['container.tertiary'],
      surfaceContainerHighest: p['container.contrast'],
      inverseSurface: p['container.inverse'],
      onInverseSurface: inverse,
      inversePrimary: primary,
      outline: p['border.primary'],
      outlineVariant: p['border.secondary'],
      scrim: p['scrim.scrim'],
      shadow: Colors.black,
      surfaceTint: Colors.transparent,
    );

    final text = _textTheme(base.textTheme, f).apply(
      bodyColor: p['content.primary'],
      displayColor: p['content.primary'],
    );
    final primaryText = _textTheme(base.primaryTextTheme, f).apply(
      bodyColor: p['content.primary'],
      displayColor: p['content.primary'],
    );
    RoundedRectangleBorder shape(SxxwComponentRadius radius) =>
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(f.componentRadius(radius)),
        );
    WidgetStateProperty<Color?> stateColor(Color normal, {Color? disabled}) =>
        WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? disabled ?? cc[SxxwComponentColorToken.buttonDisabledForeground]
              : normal,
        );

    ButtonStyle button(ButtonStyle? host, Color foreground, {Color? fill}) =>
        (host ?? const ButtonStyle()).copyWith(
          foregroundColor: stateColor(foreground),
          backgroundColor: fill == null
              ? null
              : stateColor(
                  fill,
                  disabled:
                      cc[SxxwComponentColorToken.buttonDisabledBackground],
                ),
          overlayColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.any(
                  {
                    WidgetState.hovered,
                    WidgetState.focused,
                    WidgetState.pressed,
                  }.contains,
                )
                ? hover
                : Colors.transparent,
          ),
          shape: WidgetStatePropertyAll(shape(SxxwComponentRadius.button)),
          minimumSize: WidgetStatePropertyAll(Size(0, f.controlHeight)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        );
    OutlineInputBorder inputBorder(Color line) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(
        f.componentRadius(SxxwComponentRadius.input),
      ),
      borderSide: BorderSide(color: line),
    );

    var result = base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: p['background.primary'],
      canvasColor: p['container.primary'],
      cardColor: p['container.primary2'],
      dividerColor: p['border.primary'],
      disabledColor: p['content.disabled'],
      hoverColor: hover,
      focusColor: hover,
      highlightColor: hover,
      splashColor: hover,
      textTheme: text,
      primaryTextTheme: primaryText,
      iconTheme: base.iconTheme.copyWith(
        color: p['content.secondary'],
        size: f.controlIconSize,
      ),
      primaryIconTheme: base.primaryIconTheme.copyWith(
        color: p['content.primary'],
        size: f.controlIconSize,
      ),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: p['background.secondary'],
        foregroundColor: p['content.primary'],
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: base.cardTheme.copyWith(
        color: p['container.primary2'],
        shape: shape(SxxwComponentRadius.card),
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: base.dividerTheme.copyWith(color: p['border.primary']),
      filledButtonTheme: FilledButtonThemeData(
        style: button(base.filledButtonTheme.style, inverse, fill: primary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button(base.elevatedButtonTheme.style, inverse, fill: primary),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button(base.outlinedButtonTheme.style, p['content.primary'])
            .copyWith(
              side: WidgetStatePropertyAll(
                BorderSide(color: p['border.primary']),
              ),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: button(base.textButtonTheme.style, primary),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: button(base.iconButtonTheme.style, p['content.secondary'])
            .copyWith(
              shape: WidgetStatePropertyAll(
                shape(SxxwComponentRadius.iconButton),
              ),
              minimumSize: WidgetStatePropertyAll(Size.square(f.controlHeight)),
            ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: cc[SxxwComponentColorToken.inputFill],
        hoverColor: hover,
        border: inputBorder(p['border.primary']),
        enabledBorder: inputBorder(p['border.primary']),
        disabledBorder: inputBorder(p['border.primary']),
        focusedBorder: inputBorder(primary),
        errorBorder: inputBorder(p['functional.red']),
        focusedErrorBorder: inputBorder(p['functional.red']),
        labelStyle: (base.inputDecorationTheme.labelStyle ?? text.bodySmall!)
            .copyWith(color: color(SxxwColorToken.contentLabel)),
        hintStyle: (base.inputDecorationTheme.hintStyle ?? text.bodyMedium!)
            .copyWith(color: cc[SxxwComponentColorToken.inputHint]),
        errorStyle: (base.inputDecorationTheme.errorStyle ?? text.bodySmall!)
            .copyWith(
              color: p['functional.red'],
              height: f.lineHeight(SxxwLineHeight.relaxed),
            ),
        prefixIconColor: color(SxxwColorToken.contentFaintFixed),
        suffixIconColor: color(SxxwColorToken.contentFaintFixed),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: p['container.primary'],
        barrierColor: p['scrim.scrim'],
        surfaceTintColor: Colors.transparent,
        shape: shape(SxxwComponentRadius.dialog),
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: color(SxxwColorToken.backgroundFloat),
        modalBackgroundColor: color(SxxwColorToken.backgroundFloat),
        modalBarrierColor: p['scrim.scrim'],
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(f.componentRadius(SxxwComponentRadius.sheet)),
          ),
        ),
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: cc[SxxwComponentColorToken.menuFill],
        surfaceTintColor: Colors.transparent,
        shape: shape(SxxwComponentRadius.menu),
      ),
      menuTheme: MenuThemeData(
        style: (base.menuTheme.style ?? const MenuStyle()).copyWith(
          backgroundColor: WidgetStatePropertyAll(
            color(SxxwColorToken.backgroundFloat),
          ),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shape: WidgetStatePropertyAll(shape(SxxwComponentRadius.menu)),
        ),
      ),
      tooltipTheme: base.tooltipTheme.copyWith(
        decoration: BoxDecoration(
          color: color(SxxwColorToken.backgroundPopover),
          borderRadius: BorderRadius.circular(
            f.componentRadius(SxxwComponentRadius.menu),
          ),
        ),
        textStyle: (base.tooltipTheme.textStyle ?? text.bodySmall!).copyWith(
          color: p['content.primary'],
        ),
      ),
      checkboxTheme: base.checkboxTheme.copyWith(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? cc[SxxwComponentColorToken.checkboxFill]
              : Colors.transparent,
        ),
        checkColor: WidgetStatePropertyAll(
          cc[SxxwComponentColorToken.checkboxMark],
        ),
        side: BorderSide(color: cc[SxxwComponentColorToken.checkboxBorder]),
        shape: shape(SxxwComponentRadius.checkbox),
      ),
      switchTheme: base.switchTheme.copyWith(
        thumbColor: WidgetStatePropertyAll(inverse),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : color(SxxwColorToken.borderTrack),
        ),
      ),
      sliderTheme: base.sliderTheme.copyWith(
        activeTrackColor: color(SxxwColorToken.contentBright),
        inactiveTrackColor: color(SxxwColorToken.borderTrack),
        thumbColor: color(SxxwColorToken.surfaceContrast),
        overlayColor: hover,
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        labelColor: p['content.primary'],
        unselectedLabelColor: p['content.secondary'],
        indicatorColor: primary,
        dividerColor: p['border.primary'],
      ),
      textSelectionTheme: base.textSelectionTheme.copyWith(
        cursorColor: primary,
        selectionColor: tint,
        selectionHandleColor: primary,
      ),
      progressIndicatorTheme: base.progressIndicatorTheme.copyWith(
        color: primary,
      ),
      extensions: [
        ...base.extensions.values.where(
          (e) =>
              e is! SxxwColors &&
              e is! SxxwComponentColors &&
              e is! SxxwSemanticColors &&
              e is! SxxwFoundations,
        ),
        c,
        p,
        cc,
        f,
      ],
    );
    result = builder?.call(result) ?? result;
    if (result.brightness != base.brightness ||
        result.colorScheme.brightness != base.brightness ||
        result.extension<SxxwColors>() == null ||
        result.extension<SxxwComponentColors>() == null ||
        result.extension<SxxwSemanticColors>() == null ||
        result.extension<SxxwFoundations>() == null) {
      throw StateError(
        'Host builder must preserve brightness and all SXXW theme extensions',
      );
    }
    return result;
  }
}

TextTheme _textTheme(TextTheme base, SxxwFoundations f) => TextTheme(
  displayLarge: f.textStyle(SxxwTextRole.displayLarge, base: base.displayLarge),
  displayMedium: f.textStyle(
    SxxwTextRole.displayMedium,
    base: base.displayMedium,
  ),
  displaySmall: f.textStyle(SxxwTextRole.displaySmall, base: base.displaySmall),
  headlineLarge: f.textStyle(
    SxxwTextRole.headlineLarge,
    base: base.headlineLarge,
  ),
  headlineMedium: f.textStyle(
    SxxwTextRole.headlineMedium,
    base: base.headlineMedium,
  ),
  headlineSmall: f.textStyle(
    SxxwTextRole.headlineSmall,
    base: base.headlineSmall,
  ),
  titleLarge: f.textStyle(SxxwTextRole.titleLarge, base: base.titleLarge),
  titleMedium: f.textStyle(SxxwTextRole.titleMedium, base: base.titleMedium),
  titleSmall: f.textStyle(SxxwTextRole.titleSmall, base: base.titleSmall),
  bodyLarge: f.textStyle(SxxwTextRole.bodyLarge, base: base.bodyLarge),
  bodyMedium: f.textStyle(SxxwTextRole.bodyMedium, base: base.bodyMedium),
  bodySmall: f.textStyle(SxxwTextRole.bodySmall, base: base.bodySmall),
  labelLarge: f.textStyle(SxxwTextRole.labelLarge, base: base.labelLarge),
  labelMedium: f.textStyle(SxxwTextRole.labelMedium, base: base.labelMedium),
  labelSmall: f.textStyle(SxxwTextRole.labelSmall, base: base.labelSmall),
);
