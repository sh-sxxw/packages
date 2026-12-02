// Adapted with the user's authorization from a_elements at
// 3c256f1dc2d470e3b9d7fe788f2d295528708e25, navigation/liquid_glass_tab_bar.dart.
// Upstream notice: Proprietary. All rights reserved. See THIRD_PARTY_NOTICES.md.
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

/// 一个玻璃 Tab 的展示内容；文案、语义和图标由宿主提供。
@immutable
final class SxxwLiquidGlassTab {
  const SxxwLiquidGlassTab({required this.icon, required this.label});
  final Widget icon;
  final String label;
}

/// 受控玻璃底栏，保留既有应用的布局和视觉配方。
///
/// 仅通知 onSelected，不修改选中值、不创建路由或持有页面。
/// 宿主将其放入 extendBody 为 true 的 Scaffold.bottomNavigationBar，
/// 并在挂载前等待 initialize 完成 shader 预热。
class SxxwLiquidGlassTabBar extends StatelessWidget {
  SxxwLiquidGlassTabBar({
    super.key,
    required List<SxxwLiquidGlassTab> tabs,
    required this.selectedIndex,
    required this.onSelected,
  }) : tabs = List.unmodifiable(tabs) {
    if (tabs.isEmpty) {
      throw ArgumentError.value(tabs, 'tabs', 'Must not be empty');
    }
    for (final tab in this.tabs) {
      if (tab.label.trim().isEmpty)
        throw ArgumentError('A glass tab requires a semantic label');
    }
    if (selectedIndex < 0 || selectedIndex >= tabs.length) {
      throw RangeError.index(selectedIndex, tabs, 'selectedIndex');
    }
  }

  static const height = 64.0;
  static const horizontalPadding = 20.0;
  static const verticalPadding = 20.0;
  static const extent = height + verticalPadding * 2;
  static const padding = EdgeInsets.symmetric(
    horizontal: horizontalPadding,
    vertical: verticalPadding,
  );

  final List<SxxwLiquidGlassTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  /// 标准玻璃背景和指示器在原生首帧前预热，不启动监控或业务生命周期。
  static Future<void> initialize() => LiquidGlassWidgets.initialize(
    enablePerformanceMonitor: false,
    warmUpMode: GlassWarmUpMode.never,
  );

  @override
  Widget build(BuildContext context) {
    final hasTheme = Theme.maybeBrightnessOf(context) != null;
    final theme = hasTheme ? Theme.of(context) : SxxwTheme.lightTheme;
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final glass = LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: GlassThemeData.simple(
        quality: GlassQuality.standard,
        style: GlassStyle.classic,
      ),
      child: GlassTabBar.bottom(
        // Pin the original recipe instead of inheriting the new iOS 27 defaults.
        iconSize: 24,
        labelFontSize: 11,
        magnification: 1.15,
        indicatorSettings: LiquidGlassSettings.classicIndicator,
        // Directional geometry keeps the original 8px lift; the upstream
        // EdgeInsets default is now resolved to 10.5px on standard quality.
        indicatorExpansion: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        barHeight: height,
        horizontalPadding: horizontalPadding,
        verticalPadding: verticalPadding,
        quality: GlassQuality.standard,
        settings: LiquidGlassSettings(
          thickness: 30,
          blur: 3,
          chromaticAberration: .3,
          refractiveIndex: 1.59,
          saturation: .7,
          lightIntensity: dark ? .22 : .3,
          ambientStrength: .12,
          glassColor: colors.surface.withValues(alpha: dark ? .06 : .1),
        ),
        indicatorColor: colors.onSurface.withValues(alpha: .06),
        interactionGlowColor: colors.onSurface.withValues(alpha: .04),
        glowOpacity: .2,
        selectedIndex: selectedIndex,
        onTabSelected: onSelected,
        selectedIconColor: colors.primary,
        selectedLabelColor: colors.primary,
        tabs: [
          for (final tab in tabs) GlassTab(icon: tab.icon, label: tab.label),
        ],
      ),
    );
    // Keep fallback material parameters and the package's brightness resolver
    // on the same explicit theme, even when the surrounding system is dark.
    return hasTheme ? glass : Theme(data: theme, child: glass);
  }
}
