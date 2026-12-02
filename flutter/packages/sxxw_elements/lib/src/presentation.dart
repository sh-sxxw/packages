import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'style.dart';
import 'motion.dart';

enum SxxwDismissReason {
  confirmed,
  cancelled,
  barrier,
  back,
  programmatic,
  hostRemoved,
}

@immutable
class SxxwDismissResult<T> {
  const SxxwDismissResult.confirmed(this.value)
    : reason = SxxwDismissReason.confirmed;
  factory SxxwDismissResult.dismissed(SxxwDismissReason reason) {
    if (reason == SxxwDismissReason.confirmed)
      throw ArgumentError('Use confirmed(value)');
    return SxxwDismissResult._(reason, null);
  }
  const SxxwDismissResult._(this.reason, this.value);
  final SxxwDismissReason reason;
  final T? value;
  bool get isConfirmed => reason == SxxwDismissReason.confirmed;
}

/// One handle per presentation. A result settles once, including host teardown.
/// Async operations belong to the host; call confirm only after they succeed.
class SxxwPresentationController<T> {
  final _result = Completer<SxxwDismissResult<T>>();
  _ElementRoute<T>? _route;
  bool _used = false;
  SxxwDismissResult<T>? _locked;
  Future<SxxwDismissResult<T>> get result => _result.future;
  bool get isCompleted => _result.isCompleted;
  bool get isClosing => _locked != null && !isCompleted;

  bool confirm(T value) => _close(SxxwDismissResult<T>.confirmed(value));
  bool dismiss([SxxwDismissReason reason = SxxwDismissReason.programmatic]) {
    if (reason == SxxwDismissReason.confirmed)
      throw ArgumentError('Use confirm(value)');
    return _close(SxxwDismissResult<T>.dismissed(reason));
  }

  bool _close(SxxwDismissResult<T> result) {
    final route = _route;
    if (_locked != null ||
        isCompleted ||
        route == null ||
        route.navigator == null)
      return false;
    // Mark before requesting pop: competing callbacks cannot deliver twice.
    _lock(result);
    if (route.isCurrent) {
      route.navigator!.pop(result);
    } else {
      route.navigator!.removeRoute(route, result);
    }
    return true;
  }

  void _lock(SxxwDismissResult<T> result) {
    _locked ??= result;
  }

  void _deliver() {
    _lock(SxxwDismissResult<T>.dismissed(SxxwDismissReason.hostRemoved));
    if (!_result.isCompleted) _result.complete(_locked);
  }
}

typedef SxxwPresentationBuilder<T> =
    Widget Function(
      BuildContext context,
      SxxwPresentationController<T> controller,
    );

Future<SxxwDismissResult<T>> showSxxwDialog<T>({
  required BuildContext context,
  required SxxwPresentationBuilder<T> builder,
  SxxwPresentationController<T>? controller,
  bool barrierDismissible = false,
  bool allowBack = true,
  bool useRootNavigator = false,
  String? barrierLabel,
}) => _show(
  context,
  builder,
  controller,
  false,
  barrierDismissible,
  allowBack,
  useRootNavigator,
  barrierLabel,
);

Future<SxxwDismissResult<T>> showSxxwSheet<T>({
  required BuildContext context,
  required SxxwPresentationBuilder<T> builder,
  SxxwPresentationController<T>? controller,
  bool barrierDismissible = true,
  bool allowBack = true,
  bool useRootNavigator = false,
  String? barrierLabel,
}) => _show(
  context,
  builder,
  controller,
  true,
  barrierDismissible,
  allowBack,
  useRootNavigator,
  barrierLabel,
);

Future<SxxwDismissResult<T>> _show<T>(
  BuildContext context,
  SxxwPresentationBuilder<T> builder,
  SxxwPresentationController<T>? controller,
  bool sheet,
  bool barrierDismissible,
  bool allowBack,
  bool root,
  String? label, [
  bool choice = false,
]) {
  final handle = controller ?? SxxwPresentationController<T>();
  if (handle._used)
    throw StateError('A presentation controller can only be used once');
  handle._used = true;
  final navigator = Navigator.of(context, rootNavigator: root);
  final route = _ElementRoute<T>(
    handle: handle,
    builder: builder,
    sheet: sheet,
    choice: choice,
    dismissible: barrierDismissible,
    allowBack: allowBack,
    label: label ?? MaterialLocalizations.of(context).modalBarrierDismissLabel,
    scrim: context.sxxwSemantic['scrim.scrim'],
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    themeController: SxxwThemeScope.maybeOf(context),
    reduceMotion: MediaQuery.disableAnimationsOf(context),
  );
  handle._route = route;
  try {
    unawaited(navigator.push(route));
  } catch (error, stack) {
    handle._result.completeError(error, stack);
  }
  return handle.result;
}

class _ElementRoute<T> extends PopupRoute<SxxwDismissResult<T>> {
  _ElementRoute({
    required this.handle,
    required this.builder,
    required this.sheet,
    required this.choice,
    required this.dismissible,
    required this.allowBack,
    required this.label,
    required this.scrim,
    required this.themes,
    required this.themeController,
    required this.reduceMotion,
  }) : super(
         requestFocus: true,
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
       );
  final SxxwPresentationController<T> handle;
  final SxxwPresentationBuilder<T> builder;
  final bool sheet, choice, dismissible, allowBack;
  bool reduceMotion;
  bool _snapScheduled = false;
  void motionPolicy(bool enabled) {
    reduceMotion = !enabled;
    controller!.duration = transitionDuration;
    controller!.reverseDuration = reverseTransitionDuration;
    if (!enabled && !_snapScheduled && controller!.isAnimating) {
      _snapScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _snapScheduled = false;
        if (navigator != null && reduceMotion) {
          controller!.stop();
          controller!.value = handle.isClosing ? 0 : 1;
        }
      });
    }
  }

  final String label;
  final Color scrim;
  final CapturedThemes themes;
  final SxxwThemeController? themeController;
  late final _PlatformObserver _platformObserver = _PlatformObserver(
    changedExternalState,
  );
  @override
  bool get barrierDismissible => dismissible;
  @override
  Color get barrierColor {
    final controller = themeController;
    if (controller == null) return scrim;
    final dark =
        controller.mode == ThemeMode.dark ||
        controller.mode == ThemeMode.system &&
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                Brightness.dark;
    return (dark ? controller.darkTheme : controller.lightTheme)
        .extension<SxxwSemanticColors>()!['scrim.scrim'];
  }

  @override
  void install() {
    super.install();
    themeController?.addListener(changedExternalState);
    WidgetsBinding.instance.addObserver(_platformObserver);
  }

  @override
  String get barrierLabel => label;
  @override
  Duration get transitionDuration => reduceMotion
      ? Duration.zero
      : Duration(
          milliseconds: !sheet
              ? 150
              : choice
              ? 250
              : 220,
        );
  @override
  Duration get reverseTransitionDuration => reduceMotion
      ? Duration.zero
      : Duration(
          milliseconds: !sheet
              ? 150
              : choice
              ? 200
              : 180,
        );
  @override
  RoutePopDisposition get popDisposition =>
      allowBack ? super.popDisposition : RoutePopDisposition.doNotPop;
  @override
  bool didPop(SxxwDismissResult<T>? result) {
    final resolved =
        result ?? SxxwDismissResult<T>.dismissed(SxxwDismissReason.back);
    // Explicitly closing this presentation also closes local menu history.
    // A user back still consumes one local entry before dismissing the dialog.
    if (handle.isClosing) {
      while (willHandlePopInternally) {
        if (super.didPop(resolved)) return true;
      }
    }
    return super.didPop(resolved);
  }

  @override
  void didComplete(SxxwDismissResult<T>? result) {
    handle._lock(
      result ?? SxxwDismissResult<T>.dismissed(SxxwDismissReason.hostRemoved),
    );
    super.didComplete(result);
  }

  @override
  void dispose() {
    themeController?.removeListener(changedExternalState);
    WidgetsBinding.instance.removeObserver(_platformObserver);
    handle._route = null;
    super.dispose();
    // Navigator disposes the route after its overlay descendants unmount.
    handle._deliver();
  }

  @override
  Widget buildModalBarrier() => Builder(
    builder: (context) => _PresentationBarrier(
      animation: animation!,
      enabled: elementMotionEnabled(context),
      panel: sheet && !choice,
      color: barrierColor,
      dismissible: dismissible,
      label: label,
      onDismiss: dismissible
          ? () => handle.dismiss(SxxwDismissReason.barrier)
          : null,
    ),
  );
  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    Widget content = Builder(builder: (context) => builder(context, handle));
    if (themeController case final controller?) {
      content = _LiveTheme(controller: controller, child: content);
    }
    return themes.wrap(
      FocusTraversalGroup(
        child: SafeArea(
          top: !sheet,
          child: AnimatedPadding(
            duration: elementMotionEnabled(context)
                ? const Duration(milliseconds: 120)
                : Duration.zero,
            curve: Curves.easeOut,
            padding:
                MediaQuery.viewInsetsOf(context) +
                EdgeInsets.all(sheet ? 0 : 20),
            child: Align(
              alignment: sheet ? Alignment.bottomCenter : Alignment.center,
              child: Semantics(
                scopesRoute: true,
                explicitChildNodes: true,
                child: _PresentationTransition(
                  animation: animation,
                  route: this,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => child;
}

class _PresentationTransition extends StatefulWidget {
  const _PresentationTransition({
    required this.animation,
    required this.route,
    required this.child,
  });
  final Animation<double> animation;
  final _ElementRoute<dynamic> route;
  final Widget child;
  @override
  State<_PresentationTransition> createState() =>
      _PresentationTransitionState();
}

class _PresentationTransitionState extends State<_PresentationTransition> {
  double _offset = 1,
      _opacity = 0,
      _exitPosition = 0,
      _exitOpacity = 1,
      _reverseStart = 1;
  bool _wasLeaving = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.route.motionPolicy(elementMotionEnabled(context));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    child: widget.child,
    builder: (context, child) {
      final p = widget.animation.value,
          leaving = widget.animation.status == AnimationStatus.reverse;
      final enabled = elementMotionEnabled(context);
      if (leaving && !_wasLeaving) {
        _exitPosition = _offset;
        _exitOpacity = _opacity;
        _reverseStart = p;
      }
      _wasLeaving = leaving;
      final route = widget.route;
      if (!enabled) {
        _offset = 0;
        _opacity = leaving || route.handle.isClosing ? 0 : 1;
      } else if (!route.sheet) {
        _offset = 0;
        _opacity = Curves.easeOut.transform(p);
      } else if (route.choice) {
        _offset = 1 - const Cubic(0, 0, .2, 1).transform(p);
        _opacity = 1;
      } else if (leaving) {
        final t = Curves.easeIn.transform(
          _reverseStart == 0 ? 1 : (1 - p / _reverseStart).clamp(0.0, 1.0),
        );
        _offset = _exitPosition + .3 * t;
        _opacity = _exitOpacity * (1 - t);
      } else {
        _offset = 1 - const Cubic(.32, .72, 0, 1).transform(p);
        _opacity = 1 - _offset;
      }
      return IgnorePointer(
        ignoring: leaving || route.handle.isClosing,
        child: Opacity(
          key: const ValueKey('sxxw-presentation-opacity'),
          opacity: _opacity,
          child: FractionalTranslation(
            key: const ValueKey('sxxw-presentation-offset'),
            translation: Offset(0, _offset),
            child: child,
          ),
        ),
      );
    },
  );
}

class _PresentationBarrier extends StatefulWidget {
  const _PresentationBarrier({
    required this.animation,
    required this.enabled,
    required this.panel,
    required this.color,
    required this.dismissible,
    required this.label,
    required this.onDismiss,
  });
  final Animation<double> animation;
  final bool enabled, panel, dismissible;
  final Color color;
  final String label;
  final VoidCallback? onDismiss;
  @override
  State<_PresentationBarrier> createState() => _PresentationBarrierState();
}

class _PresentationBarrierState extends State<_PresentationBarrier> {
  double _alpha = 0, _exitAlpha = 1, _reverseStart = 1;
  bool _wasLeaving = false;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    builder: (context, _) {
      final p = widget.animation.value,
          leaving = widget.animation.status == AnimationStatus.reverse;
      if (leaving && !_wasLeaving) {
        _exitAlpha = _alpha;
        _reverseStart = p;
      }
      _wasLeaving = leaving;
      if (!widget.enabled) {
        _alpha = leaving ? 0 : 1;
      } else if (!widget.panel) {
        _alpha = Curves.ease.transform(p);
      } else if (leaving) {
        _alpha =
            _exitAlpha *
            (1 -
                Curves.ease.transform(
                  ((_reverseStart - p) * 180 / 150).clamp(0.0, 1.0),
                ));
      } else {
        _alpha = Curves.ease.transform((p * 220 / 160).clamp(0.0, 1.0));
      }
      return ModalBarrier(
        color: widget.color.withValues(alpha: widget.color.a * _alpha),
        dismissible: widget.dismissible,
        semanticsLabel: widget.label,
        onDismiss: widget.onDismiss,
      );
    },
  );
}

class _LiveTheme extends StatelessWidget {
  const _LiveTheme({required this.controller, required this.child});
  final SxxwThemeController controller;
  final Widget child;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final dark = switch (controller.mode) {
        ThemeMode.dark => true,
        ThemeMode.light => false,
        ThemeMode.system =>
          MediaQuery.platformBrightnessOf(context) == Brightness.dark,
      };
      final resolved = dark ? controller.darkTheme : controller.lightTheme;
      final localStyle = Theme.of(context).extension<SxxwElementsTheme>();
      return Theme(
        data: localStyle == null
            ? resolved
            : resolved.copyWith(
                extensions: [
                  ...resolved.extensions.values.where(
                    (extension) => extension is! SxxwElementsTheme,
                  ),
                  localStyle,
                ],
              ),
        child: child,
      );
    },
  );
}

class SxxwDialog extends StatelessWidget {
  const SxxwDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.onCloseRequested,
    this.closeLabel,
  });
  final String title;
  final Widget content;
  final List<Widget> actions;
  final VoidCallback? onCloseRequested;
  final String? closeLabel;
  @override
  Widget build(BuildContext context) => _Panel(
    title: title,
    content: content,
    actions: actions,
    onCloseRequested: onCloseRequested,
    closeLabel: closeLabel,
    sheet: false,
  );
}

class SxxwSheet extends StatelessWidget {
  const SxxwSheet({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.onCloseRequested,
    this.closeLabel,
  });
  final String title;
  final Widget content;
  final List<Widget> actions;
  final VoidCallback? onCloseRequested;
  final String? closeLabel;
  @override
  Widget build(BuildContext context) => _Panel(
    title: title,
    content: content,
    actions: actions,
    onCloseRequested: onCloseRequested,
    closeLabel: closeLabel,
    sheet: true,
  );
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.content,
    required this.actions,
    required this.onCloseRequested,
    required this.closeLabel,
    required this.sheet,
  });
  final String title;
  final Widget content;
  final List<Widget> actions;
  final VoidCallback? onCloseRequested;
  final String? closeLabel;
  final bool sheet;
  @override
  Widget build(BuildContext context) {
    if (onCloseRequested != null &&
        (closeLabel == null || closeLabel!.trim().isEmpty)) {
      throw ArgumentError('Close action requires a localized closeLabel');
    }
    final f = context.sxxwFoundations;
    final cc = context.sxxwComponents;
    final radius = Radius.circular(
      f.componentRadius(
        sheet ? SxxwComponentRadius.sheet : SxxwComponentRadius.dialog,
      ),
    );
    final insets = MediaQuery.viewInsetsOf(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: sheet ? 640 : 472,
        maxHeight:
            (MediaQuery.sizeOf(context).height -
                    insets.vertical -
                    MediaQuery.paddingOf(context).vertical -
                    40)
                .clamp(0, double.infinity),
      ),
      child: Material(
        color: cc[SxxwComponentColorToken.appDialogFill],
        borderRadius: sheet
            ? BorderRadius.vertical(top: radius)
            : BorderRadius.all(radius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                20,
                12,
                onCloseRequested == null ? 20 : 8,
                12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: cc[SxxwComponentColorToken.appDialogValue],
                            ),
                      ),
                    ),
                  ),
                  if (onCloseRequested != null)
                    IconButton(
                      tooltip: closeLabel,
                      onPressed: onCloseRequested,
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: content,
              ),
            ),
            if (actions.isNotEmpty) ...[
              Divider(
                height: 1,
                color: cc[SxxwComponentColorToken.appDialogDivider],
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(
                  builder: (context, bounds) {
                    final vertical =
                        actions.length > 2 ||
                        bounds.maxWidth < 320 ||
                        MediaQuery.textScalerOf(context).scale(14) > 20;
                    return vertical
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final action in actions)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: action,
                                ),
                            ],
                          )
                        : Row(
                            children: [
                              for (final action in actions)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    child: action,
                                  ),
                                ),
                            ],
                          );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<SxxwDismissResult<T>> showSxxwChoiceSheet<T extends Object>({
  required BuildContext context,
  required String title,
  required List<SxxwOption<T>> options,
  T? value,
  String? closeLabel,
  bool useRootNavigator = false,
}) {
  final choices = validatedOptions(options);
  return _show<T>(
    context,
    (context, handle) => SxxwSheet(
      title: title,
      closeLabel: closeLabel,
      onCloseRequested: closeLabel == null
          ? null
          : () => handle.dismiss(SxxwDismissReason.cancelled),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in choices)
            ListTile(
              enabled: item.enabled,
              selected: value == item.value,
              leading: item.icon == null ? null : Icon(item.icon),
              title: Text(item.label),
              trailing: item.value == value ? const Icon(Icons.check) : null,
              onTap: !item.enabled ? null : () => handle.confirm(item.value),
            ),
        ],
      ),
    ),
    null,
    true,
    true,
    true,
    useRootNavigator,
    null,
    true,
  );
}

class _PlatformObserver extends WidgetsBindingObserver {
  _PlatformObserver(this.changed);
  final VoidCallback changed;
  @override
  void didChangePlatformBrightness() {
    changed();
  }
}
