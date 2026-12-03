import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sxxw_theme/sxxw_theme.dart';

import 'motion.dart';
import 'p1_models.dart';
import 'p1_popup.dart';
import 'presentation.dart';

typedef SxxwMonthLabel = String Function(int year, int month);
const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Inline single-date draft editor. Only confirmation requests a committed value.
class SxxwDateCalendar extends StatelessWidget {
  SxxwDateCalendar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.displayMonth,
    this.constraints,
    this.onCancel,
    this.confirmLabel,
    this.cancelLabel,
    this.monthLabelBuilder,
    this.weekdayLabels = _weekdays,
    this.firstWeekday = 0,
    this.enabled = true,
  });
  final SxxwCivilDate? value;
  final SxxwCivilDate displayMonth;
  final SxxwDateConstraints? constraints;
  final ValueChanged<SxxwCivilDate>? onChanged;
  final VoidCallback? onCancel;
  final String? confirmLabel, cancelLabel;
  final SxxwMonthLabel? monthLabelBuilder;
  final List<String> weekdayLabels;
  final int firstWeekday;
  final bool enabled;
  @override
  Widget build(BuildContext context) => _CalendarPanel(
    value: value,
    displayMonth: displayMonth,
    constraints: constraints ?? SxxwDateConstraints(),
    onConfirm: (v) => onChanged?.call(v as SxxwCivilDate),
    onCancel: onCancel,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    monthLabelBuilder: monthLabelBuilder,
    weekdayLabels: weekdayLabels,
    firstWeekday: firstWeekday,
    enabled: enabled,
  );
}

class SxxwDateRangeCalendar extends StatelessWidget {
  SxxwDateRangeCalendar({
    super.key,
    required this.value,
    required this.onChanged,
    required this.displayMonth,
    this.constraints,
    this.onCancel,
    this.confirmLabel,
    this.cancelLabel,
    this.monthLabelBuilder,
    this.weekdayLabels = _weekdays,
    this.firstWeekday = 0,
    this.enabled = true,
  });
  final SxxwCivilDateRange? value;
  final SxxwCivilDate displayMonth;
  final SxxwDateConstraints? constraints;
  final ValueChanged<SxxwCivilDateRange>? onChanged;
  final VoidCallback? onCancel;
  final String? confirmLabel, cancelLabel;
  final SxxwMonthLabel? monthLabelBuilder;
  final List<String> weekdayLabels;
  final int firstWeekday;
  final bool enabled;
  @override
  Widget build(BuildContext context) => _CalendarPanel(
    rangeValue: value,
    isRange: true,
    displayMonth: displayMonth,
    constraints: constraints ?? SxxwDateConstraints(),
    onConfirm: (v) => onChanged?.call(v as SxxwCivilDateRange),
    onCancel: onCancel,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    monthLabelBuilder: monthLabelBuilder,
    weekdayLabels: weekdayLabels,
    firstWeekday: firstWeekday,
    enabled: enabled,
  );
}

class _CalendarPanel extends StatefulWidget {
  _CalendarPanel({
    this.value,
    this.rangeValue,
    this.isRange = false,
    this.reconcileAfterConfirm = true,
    required this.displayMonth,
    required this.constraints,
    required this.onConfirm,
    required this.onCancel,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.monthLabelBuilder,
    required List<String> weekdayLabels,
    required this.firstWeekday,
    required this.enabled,
  }) : weekdayLabels = List.unmodifiable(weekdayLabels) {
    if (firstWeekday < 0 ||
        firstWeekday > 6 ||
        weekdayLabels.length != 7 ||
        weekdayLabels.any((e) => e.trim().isEmpty)) {
      throw ArgumentError('Expected seven weekday names and firstWeekday0...6');
    }
  }
  final SxxwCivilDate? value;
  final SxxwCivilDateRange? rangeValue;
  final bool isRange, enabled, reconcileAfterConfirm;
  final SxxwCivilDate displayMonth;
  final SxxwDateConstraints constraints;
  final ValueChanged<Object> onConfirm;
  final VoidCallback? onCancel;
  final String? confirmLabel, cancelLabel;
  final SxxwMonthLabel? monthLabelBuilder;
  final List<String> weekdayLabels;
  final int firstWeekday;
  @override
  State<_CalendarPanel> createState() => _CalendarPanelState();
}

class _CalendarPanelState extends State<_CalendarPanel> {
  late SxxwCivilDate _month = widget.displayMonth.firstOfMonth;
  late SxxwCivilDate _cursor = _cursorForMonth();
  SxxwCivilDate? _date, _anchor;
  SxxwCivilDateRange? _range;
  final _focus = FocusNode();
  bool _hasFocus = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _reset();
  }

  SxxwCivilDate _cursorForMonth() {
    final selected = widget.value ?? widget.rangeValue?.start;
    return selected != null && selected.firstOfMonth == _month
        ? selected
        : _month;
  }

  void _reset() {
    _date = widget.value;
    _range = widget.rangeValue;
    _anchor = null;
  }

  @override
  void didUpdateWidget(_CalendarPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.rangeValue != widget.rangeValue ||
        oldWidget.isRange != widget.isRange) {
      _generation++;
      _reset();
    }
    if (oldWidget.displayMonth.firstOfMonth !=
        widget.displayMonth.firstOfMonth) {
      _month = widget.displayMonth.firstOfMonth;
      _cursor = _cursorForMonth();
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _valid => widget.isRange
      ? _range != null && widget.constraints.allowsRange(_range!)
      : _date != null && widget.constraints.allows(_date!);
  void _pick(SxxwCivilDate date) {
    if (!widget.enabled || !widget.constraints.allows(date)) return;
    _focus.requestFocus();
    setState(() {
      _cursor = date;
      if (!widget.isRange) {
        _date = date;
        return;
      }
      if (_anchor == null || date.isBefore(_anchor!)) {
        _anchor = date;
        _range = null;
      } else {
        final candidate = SxxwCivilDateRange(_anchor!, date);
        if (!widget.constraints.allowsRange(candidate)) {
          _anchor = date;
          _range = null;
        } else {
          _range = candidate;
          _anchor = null;
        }
      }
    });
  }

  void _confirm() {
    if (!widget.enabled || !_valid) return;
    widget.onConfirm(widget.isRange ? _range! : _date!);
    // Inline editors immediately reconcile controlled state. An anchored
    // editor keeps its locked draft painted while the popup exits.
    if (!widget.reconcileAfterConfirm) return;
    final generation = ++_generation;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && generation == _generation) setState(_reset);
    });
  }

  void _cancel() {
    setState(_reset);
    widget.onCancel?.call();
  }

  void _moveMonth(int delta) {
    final next = _month.shiftedMonth(delta);
    if (next == null || !widget.enabled) return;
    setState(() {
      _month = next.firstOfMonth;
      _cursor = next;
    });
  }

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    if (!widget.enabled || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      _pick(_cursor);
      return KeyEventResult.handled;
    }
    SxxwCivilDate? next;
    if (key == LogicalKeyboardKey.arrowUp) next = _cursor.shiftedDay(-7);
    if (key == LogicalKeyboardKey.arrowDown) next = _cursor.shiftedDay(7);
    if (key == LogicalKeyboardKey.arrowLeft)
      next = _cursor.shiftedDay(
        Directionality.of(context) == TextDirection.rtl ? 1 : -1,
      );
    if (key == LogicalKeyboardKey.arrowRight)
      next = _cursor.shiftedDay(
        Directionality.of(context) == TextDirection.rtl ? -1 : 1,
      );
    if (key == LogicalKeyboardKey.pageUp) next = _cursor.shiftedMonth(-1);
    if (key == LogicalKeyboardKey.pageDown) next = _cursor.shiftedMonth(1);
    if (key == LogicalKeyboardKey.home) next = _month;
    if (key == LogicalKeyboardKey.end)
      next = SxxwCivilDate(
        _month.year,
        _month.month,
        SxxwCivilDate.daysInMonth(_month.year, _month.month),
      );
    if (next == null) return KeyEventResult.ignored;
    setState(() {
      _cursor = next!;
      _month = next.firstOfMonth;
    });
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final cc = context.sxxwComponents;
    final scaled = MediaQuery.textScalerOf(context).scale(12);
    final cellHeight = math.max(30.0, scaled + 12);
    final leading = (_month.weekday - widget.firstWeekday) % 7;
    final count = SxxwCivilDate.daysInMonth(_month.year, _month.month);
    final cells = ((leading + count + 6) ~/ 7) * 7;
    final monthLabel =
        widget.monthLabelBuilder?.call(_month.year, _month.month) ??
        '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
    final motion = elementMotionEnabled(context);
    final duration = motion ? const Duration(milliseconds: 120) : Duration.zero;
    return SizedBox(
      width: 268,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cc[SxxwComponentColorToken.datePickerPanel],
          borderRadius: BorderRadius.circular(
            Theme.of(context).brightness == Brightness.dark ? 8 : 6,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).previousMonthTooltip,
                    icon: const Icon(Icons.chevron_left, size: 16),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: widget.enabled && _month.shiftedMonth(-1) != null
                        ? () => _moveMonth(-1)
                        : null,
                  ),
                  Expanded(
                    child: Text(
                      monthLabel,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: cc[SxxwComponentColorToken.datePickerValue],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
                    icon: const Icon(Icons.chevron_right, size: 16),
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: widget.enabled && _month.shiftedMonth(1) != null
                        ? () => _moveMonth(1)
                        : null,
                  ),
                ],
              ),
              Row(
                children: List.generate(
                  7,
                  (i) => Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 24),
                      child: Center(
                        child: Text(
                          widget.weekdayLabels[(i + widget.firstWeekday) % 7],
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 11,
                                color:
                                    cc[SxxwComponentColorToken.datePickerMuted],
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Focus(
                focusNode: _focus,
                canRequestFocus: widget.enabled,
                onKeyEvent: _key,
                onFocusChange: (v) => setState(() => _hasFocus = v),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var row = 0; row < cells ~/ 7; row++)
                      Row(
                        children: [
                          for (var col = 0; col < 7; col++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final day = row * 7 + col - leading + 1;
                                  if (day < 1 || day > count)
                                    return SizedBox(height: cellHeight);
                                  final date = SxxwCivilDate(
                                    _month.year,
                                    _month.month,
                                    day,
                                  );
                                  final allowed =
                                      widget.enabled &&
                                      widget.constraints.allows(date);
                                  final selected = widget.isRange
                                      ? date == _anchor ||
                                            date == _range?.start ||
                                            date == _range?.end
                                      : date == _date;
                                  final within =
                                      widget.isRange &&
                                      _range != null &&
                                      _range!.contains(date);
                                  return Semantics(
                                    label: date.toString(),
                                    button: true,
                                    selected: selected,
                                    enabled: allowed,
                                    focused: _hasFocus && _cursor == date,
                                    onTap: allowed ? () => _pick(date) : null,
                                    child: ExcludeSemantics(
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          canRequestFocus: false,
                                          onTap: allowed
                                              ? () => _pick(date)
                                              : null,
                                          hoverColor:
                                              cc[SxxwComponentColorToken
                                                  .datePickerHover],
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          child: ElementVisual(
                                            duration: duration,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              color: selected
                                                  ? cc[SxxwComponentColorToken
                                                        .datePickerEndpoint]
                                                  : within
                                                  ? cc[SxxwComponentColorToken
                                                        .datePickerRange]
                                                  : Colors.transparent,
                                              border: Border.all(
                                                color:
                                                    _hasFocus && _cursor == date
                                                    ? cc[SxxwComponentColorToken
                                                          .datePickerFocus]
                                                    : Colors.transparent,
                                              ),
                                            ),
                                            child: SizedBox(
                                              height: cellHeight,
                                              child: Center(
                                                child: Text(
                                                  '$day',
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodySmall
                                                      ?.copyWith(
                                                        fontSize: 12,
                                                        color: !allowed
                                                            ? cc[SxxwComponentColorToken
                                                                  .datePickerMuted]
                                                            : selected
                                                            ? cc[SxxwComponentColorToken
                                                                  .datePickerEndpointForeground]
                                                            : cc[SxxwComponentColorToken
                                                                  .datePickerValue],
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _cancel,
                    child: Text(
                      widget.cancelLabel ??
                          MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('sxxw-date-confirm'),
                    onPressed: widget.enabled && _valid ? _confirm : null,
                    child: Text(
                      widget.confirmLabel ??
                          MaterialLocalizations.of(context).okButtonLabel,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SxxwDatePicker extends StatefulWidget {
  const SxxwDatePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.displayMonth,
    required this.placeholder,
    this.constraints,
    this.enabled = true,
    this.confirmLabel,
    this.cancelLabel,
    this.weekdayLabels = _weekdays,
    this.firstWeekday = 0,
    this.monthLabelBuilder,
    this.onDismissed,
  });
  final SxxwCivilDate? value;
  final ValueChanged<SxxwCivilDate>? onChanged;
  final SxxwCivilDate displayMonth;
  final String placeholder;
  final SxxwDateConstraints? constraints;
  final bool enabled;
  final String? confirmLabel, cancelLabel;
  final List<String> weekdayLabels;
  final int firstWeekday;
  final SxxwMonthLabel? monthLabelBuilder;
  final ValueChanged<SxxwDismissResult<SxxwCivilDate>>? onDismissed;
  @override
  State<SxxwDatePicker> createState() => _SxxwDatePickerState();
}

class _SxxwDatePickerState extends State<SxxwDatePicker> {
  final _popup = SxxwPopupController<SxxwCivilDate>();
  @override
  Widget build(BuildContext context) => SxxwPopup<SxxwCivilDate>(
    controller: _popup,
    trigger: SxxwPopupTrigger.manual,
    enabled: widget.enabled,
    placement: SxxwPopupPlacement.below,
    showArrow: false,
    maxWidth: 268,
    gap: 6,
    animation: SxxwPopupAnimation.date,
    padding: EdgeInsets.zero,
    radius: Theme.of(context).brightness == Brightness.dark ? 8 : 6,
    backgroundColor:
        context.sxxwComponents[SxxwComponentColorToken.datePickerPanel],
    onDismissed: (result) {
      try {
        if (result.isConfirmed) widget.onChanged?.call(result.value!);
      } finally {
        widget.onDismissed?.call(result);
      }
    },
    popupBuilder: (context) => _CalendarPanel(
      value: widget.value,
      reconcileAfterConfirm: false,
      enabled: widget.enabled,
      displayMonth: widget.value ?? widget.displayMonth,
      constraints: widget.constraints ?? SxxwDateConstraints(),
      weekdayLabels: widget.weekdayLabels,
      firstWeekday: widget.firstWeekday,
      monthLabelBuilder: widget.monthLabelBuilder,
      confirmLabel: widget.confirmLabel,
      cancelLabel: widget.cancelLabel,
      onConfirm: (date) {
        _popup.confirm(date as SxxwCivilDate);
      },
      onCancel: () => _popup.dismiss(SxxwDismissReason.cancelled),
    ),
    child: _DateTrigger(
      label: widget.value?.toString() ?? widget.placeholder,
      placeholder: widget.value == null,
      enabled: widget.enabled,
      onTap: _popup.toggle,
    ),
  );
}

class SxxwDateRangePicker extends StatefulWidget {
  const SxxwDateRangePicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.displayMonth,
    required this.placeholder,
    this.constraints,
    this.enabled = true,
    this.confirmLabel,
    this.cancelLabel,
    this.weekdayLabels = _weekdays,
    this.firstWeekday = 0,
    this.monthLabelBuilder,
    this.onDismissed,
  });
  final SxxwCivilDateRange? value;
  final ValueChanged<SxxwCivilDateRange>? onChanged;
  final SxxwCivilDate displayMonth;
  final String placeholder;
  final SxxwDateConstraints? constraints;
  final bool enabled;
  final String? confirmLabel, cancelLabel;
  final List<String> weekdayLabels;
  final int firstWeekday;
  final SxxwMonthLabel? monthLabelBuilder;
  final ValueChanged<SxxwDismissResult<SxxwCivilDateRange>>? onDismissed;
  @override
  State<SxxwDateRangePicker> createState() => _SxxwDateRangePickerState();
}

class _SxxwDateRangePickerState extends State<SxxwDateRangePicker> {
  final _popup = SxxwPopupController<SxxwCivilDateRange>();
  @override
  Widget build(BuildContext context) => SxxwPopup<SxxwCivilDateRange>(
    controller: _popup,
    trigger: SxxwPopupTrigger.manual,
    enabled: widget.enabled,
    placement: SxxwPopupPlacement.below,
    showArrow: false,
    maxWidth: 268,
    gap: 6,
    animation: SxxwPopupAnimation.date,
    padding: EdgeInsets.zero,
    radius: Theme.of(context).brightness == Brightness.dark ? 8 : 6,
    backgroundColor:
        context.sxxwComponents[SxxwComponentColorToken.datePickerPanel],
    onDismissed: (result) {
      try {
        if (result.isConfirmed) widget.onChanged?.call(result.value!);
      } finally {
        widget.onDismissed?.call(result);
      }
    },
    popupBuilder: (context) => _CalendarPanel(
      rangeValue: widget.value,
      isRange: true,
      reconcileAfterConfirm: false,
      enabled: widget.enabled,
      displayMonth: widget.value?.start ?? widget.displayMonth,
      constraints: widget.constraints ?? SxxwDateConstraints(),
      weekdayLabels: widget.weekdayLabels,
      firstWeekday: widget.firstWeekday,
      monthLabelBuilder: widget.monthLabelBuilder,
      confirmLabel: widget.confirmLabel,
      cancelLabel: widget.cancelLabel,
      onConfirm: (range) {
        _popup.confirm(range as SxxwCivilDateRange);
      },
      onCancel: () => _popup.dismiss(SxxwDismissReason.cancelled),
    ),
    child: _DateTrigger(
      label: widget.value?.toString() ?? widget.placeholder,
      placeholder: widget.value == null,
      enabled: widget.enabled,
      onTap: _popup.toggle,
    ),
  );
}

class _DateTrigger extends StatefulWidget {
  const _DateTrigger({
    required this.label,
    required this.placeholder,
    required this.enabled,
    required this.onTap,
  });
  final String label;
  final bool placeholder, enabled;
  final VoidCallback onTap;
  @override
  State<_DateTrigger> createState() => _DateTriggerState();
}

class _DateTriggerState extends State<_DateTrigger> {
  bool _hover = false, _focus = false;
  @override
  Widget build(BuildContext context) {
    final cc = context.sxxwComponents;
    return Opacity(
      opacity: widget.enabled ? 1 : .5,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.enabled ? widget.onTap : null,
          onHover: (v) => setState(() => _hover = v),
          onFocusChange: (v) => setState(() => _focus = v),
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ElementVisual(
                duration: elementMotionEnabled(context)
                    ? const Duration(milliseconds: 120)
                    : Duration.zero,
                decoration: BoxDecoration(
                  color: cc[SxxwComponentColorToken.datePickerControl],
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color:
                        cc[_focus
                            ? SxxwComponentColorToken.datePickerFocus
                            : _hover
                            ? SxxwComponentColorToken.datePickerHoverBorder
                            : SxxwComponentColorToken.datePickerBorder],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: cc[SxxwComponentColorToken.datePickerFaint],
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          widget.label,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 13,
                                color:
                                    cc[widget.placeholder
                                        ? SxxwComponentColorToken
                                              .datePickerFaint
                                        : SxxwComponentColorToken
                                              .datePickerValue],
                              ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.expand_more,
                        size: 14,
                        color: cc[SxxwComponentColorToken.datePickerFaint],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
