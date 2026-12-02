import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'feedback.dart';
import 'style.dart';

class SxxwButton extends StatelessWidget {
  const SxxwButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.variant = SxxwButtonVariant.filled,
    this.size,
    this.loading = false,
    this.enabled = true,
    this.style,
    this.focusNode,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final SxxwButtonVariant variant;
  final SxxwControlSize? size;
  final bool loading, enabled;
  final ButtonStyle? style;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = context.sxxwColors;
    final cc = context.sxxwComponents;
    final f = context.sxxwFoundations;
    final filled = variant == SxxwButtonVariant.filled;
    final tonal = variant == SxxwButtonVariant.tonal;
    final defaults = ButtonStyle(
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return cc[loading && filled
              ? SxxwComponentColorToken.buttonLoadingForeground
              : SxxwComponentColorToken.buttonDisabledForeground];
        }
        return c[filled
            ? SxxwColorToken.contentInverse
            : tonal || variant == SxxwButtonVariant.outlined
            ? SxxwColorToken.contentPrimary
            : SxxwColorToken.brandDefault];
      }),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (!filled && !tonal) return Colors.transparent;
        if (states.contains(WidgetState.disabled)) {
          return cc[loading && filled
              ? SxxwComponentColorToken.buttonLoadingBackground
              : SxxwComponentColorToken.buttonDisabledBackground];
        }
        if (tonal)
          return cc[states.contains(WidgetState.hovered)
              ? SxxwComponentColorToken.buttonTonalHover
              : SxxwComponentColorToken.buttonTonalBackground];
        return states.contains(WidgetState.hovered)
            ? context.sxxwSemantic['brand.hover']
            : c[SxxwColorToken.brandDefault];
      }),
      overlayColor: WidgetStatePropertyAll(c[SxxwColorToken.overlayHover]),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            f.componentRadius(SxxwComponentRadius.button),
          ),
        ),
      ),
      side: variant == SxxwButtonVariant.outlined
          ? WidgetStatePropertyAll(
              BorderSide(color: c[SxxwColorToken.borderPrimary]),
            )
          : null,
      tapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
    );
    final host = theme.extension<SxxwElementsTheme>()?.button(variant);
    final native = switch (variant) {
      SxxwButtonVariant.filled ||
      SxxwButtonVariant.tonal => theme.filledButtonTheme.style,
      SxxwButtonVariant.outlined => theme.outlinedButtonTheme.style,
      SxxwButtonVariant.text => theme.textButtonTheme.style,
    };
    final recipe = size == null
        ? const ButtonStyle()
        : ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(0, size!.height)),
            iconSize: WidgetStatePropertyAll(size!.iconSize),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(
                horizontal: f['spacing.s${size!.padding.toInt()}'],
                vertical: 6,
              ),
            ),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(size!.radius),
              ),
            ),
          );
    final resolved = (style ?? const ButtonStyle())
        .merge(recipe)
        .merge(host)
        .merge(defaults)
        .merge(native)
        .copyWith(
          textStyle: WidgetStateProperty.resolveWith((states) {
            final scopedText = host?.textStyle?.resolve(states);
            final base =
                (native?.textStyle?.resolve(states) ??
                        theme.textTheme.labelLarge)
                    ?.merge(scopedText);
            final sized = size == null
                ? base
                : base?.copyWith(
                    fontSize: f['font.size.s${size!.fontSize.toInt()}'],
                    fontWeight:
                        scopedText?.fontWeight ??
                        FontWeight
                            .values[(f['font.weight.${size!.fontSize <= 14 ? 'body' : 'heading'}'] /
                                    100 -
                                1)
                            .round()
                            .clamp(0, 8)],
                  );
            return sized?.merge(style?.textStyle?.resolve(states));
          }),
        );
    final content = Stack(
      alignment: Alignment.center,
      children: [
        Visibility(
          visible: !loading,
          maintainSize: true,
          maintainState: true,
          maintainAnimation: true,
          maintainSemantics: true,
          child: child,
        ),
        if (loading)
          ExcludeSemantics(
            child: Builder(
              builder: (context) => SxxwProgress(
                size: size?.iconSize ?? 16,
                color: DefaultTextStyle.of(context).style.color,
              ),
            ),
          ),
      ],
    );
    final action = enabled && !loading ? onPressed : null;
    return switch (variant) {
      SxxwButtonVariant.filled => FilledButton(
        onPressed: action,
        focusNode: focusNode,
        style: resolved,
        child: content,
      ),
      SxxwButtonVariant.tonal => FilledButton.tonal(
        onPressed: action,
        focusNode: focusNode,
        style: resolved,
        child: content,
      ),
      SxxwButtonVariant.outlined => OutlinedButton(
        onPressed: action,
        focusNode: focusNode,
        style: resolved,
        child: content,
      ),
      SxxwButtonVariant.text => TextButton(
        onPressed: action,
        focusNode: focusNode,
        style: resolved,
        child: content,
      ),
    };
  }
}

class SxxwIconButton extends StatelessWidget {
  const SxxwIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.enabled = true,
    this.style,
    this.focusNode,
  });
  final Widget icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool enabled;
  final ButtonStyle? style;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    if (semanticLabel.trim().isEmpty)
      throw ArgumentError('IconButton requires a semantic name');
    final colors = context.sxxwColors;
    final foundations = context.sxxwFoundations;
    return IconButton(
      icon: icon,
      tooltip: semanticLabel,
      onPressed: enabled ? onPressed : null,
      focusNode: focusNode,
      style: (style ?? const ButtonStyle())
          .merge(Theme.of(context).extension<SxxwElementsTheme>()?.iconButton)
          .merge(
            ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
              padding: WidgetStatePropertyAll(
                EdgeInsets.all(foundations.spacing(SxxwSpacingToken.s8)),
              ),
              iconSize: WidgetStatePropertyAll(foundations.controlIconSize),
              foregroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    colors[states.contains(WidgetState.disabled)
                        ? SxxwColorToken.contentDisabled
                        : SxxwColorToken.contentPrimary],
              ),
            ),
          ),
    );
  }
}
