import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;

enum SxxwCheckState {
  unchecked,
  checked,
  mixed;

  SxxwCheckState get next => switch (this) {
    unchecked => checked,
    checked => mixed,
    mixed => unchecked,
  };
}

/// Numeric domain shared by pointer, keyboard and programmatic slider updates.
@immutable
class SxxwSliderScale {
  static const _maxExactGridIndex = 9007199254740991.0;

  SxxwSliderScale({this.min = 0, this.max = 100, this.step}) {
    if (!min.isFinite || !max.isFinite || min >= max || !(max - min).isFinite) {
      throw ArgumentError('Slider requires a finite min < max and span');
    }
    if (step != null && (!step!.isFinite || step! <= 0)) {
      throw ArgumentError.value(
        step,
        'step',
        'Expected a finite positive step',
      );
    }
  }
  final double min, max;
  final double? step;
  double get span => max - min;

  double normalize(double value) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, 'value', 'Expected a finite value');
    }
    final bounded = value.clamp(min, max).toDouble();
    final increment = step;
    if (increment == null || bounded == min || bounded == max) return bounded;
    final index = ((bounded - min) / increment).floorToDouble();
    double lower, upper;
    if (index >= _maxExactGridIndex) {
      final remainder = _gridRemainder(bounded, increment);
      lower = (bounded - remainder).clamp(min, max).toDouble();
      upper = (bounded + (increment - remainder)).clamp(min, max).toDouble();
    } else {
      // Use identical grid expressions on both sides, even when the rounded
      // quotient initially places a grid point on the wrong side of bounded.
      lower = _gridPoint(index, increment);
      upper = _gridPoint(index + 1, increment);
      if (lower > bounded) {
        upper = lower;
        lower = _gridPoint(index - 1, increment);
      } else if (upper < bounded) {
        lower = upper;
        upper = _gridPoint(index + 2, increment);
      }
    }
    if (bounded == lower || bounded == upper || lower == upper) return bounded;
    final tolerance = math.min(
      (upper - lower) * 1e-9,
      4 *
          2.220446049250313e-16 *
          math.max(1.0, math.max(lower.abs(), upper.abs())),
    );
    return (bounded - lower + tolerance < upper - bounded ? lower : upper)
        .clamp(min, max)
        .toDouble();
  }

  double fraction(double value) => (normalize(value) - min) / span;
  double fromFraction(double fraction) {
    if (!fraction.isFinite) {
      throw ArgumentError.value(
        fraction,
        'fraction',
        'Expected a finite value',
      );
    }
    if (fraction <= 0) return min;
    if (fraction >= 1) return max;
    return normalize(
      fraction <= .5 ? min + fraction * span : max - (1 - fraction) * span,
    );
  }

  double _gridPoint(double index, double increment) =>
      (min + index * increment).clamp(min, max).toDouble();

  double _gridRemainder(double value, double increment) {
    // Reduce the operands before subtracting. A wide domain would otherwise
    // erase the local offset when its grid index is too large to be exact.
    final remainder = (value.remainder(increment) - min.remainder(increment))
        .remainder(increment);
    return remainder < 0 ? remainder + increment : remainder;
  }

  /// Adjacent grid point, including the shorter final segment ending at max.
  double adjacent(double value, int direction) {
    final current = normalize(value);
    if (direction == 0) return current;
    final forward = direction > 0;
    if (forward ? current >= max : current <= min) return current;
    final increment = step;
    if (increment == null) {
      final next = current + (forward ? span / 100 : -span / 100);
      return (next == current ? _adjacentDouble(current, forward) : next)
          .clamp(min, max)
          .toDouble();
    }
    final quotient = (current - min) / increment;
    if (quotient >= _maxExactGridIndex) {
      final remainder = _gridRemainder(current, increment);
      final distance = forward ? increment - remainder : -remainder;
      final candidate = current + distance;
      // The first mathematical grid point can round back to current. Check
      // the following point before falling back to the neighboring double.
      final next = candidate == current
          ? current + (distance + (forward ? increment : -increment))
          : candidate;
      if (next != current) return next.clamp(min, max).toDouble();
    } else {
      final index = forward
          ? quotient.floorToDouble()
          : quotient.ceilToDouble();
      // Compare actual grid points. A very short tail can share its rounded
      // quotient with the prior grid point. Conversely, an adjacent index can
      // round back to current even when the following grid point is distinct.
      for (var offset = -1; offset <= 2; offset++) {
        final candidate = _gridPoint(
          index + (forward ? offset : -offset),
          increment,
        );
        if (forward ? candidate > current : candidate < current)
          return candidate;
      }
    }
    // Sub-ULP grids may have indistinguishable or infinite indexes. Preserve
    // movement by using the neighboring representable value.
    return _adjacentDouble(current, forward).clamp(min, max).toDouble();
  }
}

// IEEE754 successor/predecessor using portable typed-buffer operations. Keeping
// two 32-bit words also avoids depending on a platform's signed 64-bit integer.
double _adjacentDouble(double value, bool forward) {
  if (value == 0) return forward ? double.minPositive : -double.minPositive;
  final bytes = ByteData(8)..setFloat64(0, value, Endian.big);
  var high = bytes.getUint32(0, Endian.big);
  var low = bytes.getUint32(4, Endian.big);
  if (forward == (value > 0)) {
    if (low == 0xffffffff) {
      low = 0;
      high++;
    } else {
      low++;
    }
  } else {
    if (low == 0) {
      low = 0xffffffff;
      high--;
    } else {
      low--;
    }
  }
  bytes
    ..setUint32(0, high, Endian.big)
    ..setUint32(4, low, Endian.big);
  return bytes.getFloat64(0, Endian.big);
}

/// Strict proleptic Gregorian date. No timezone, timestamp or DateTime coercion.
@immutable
class SxxwCivilDate implements Comparable<SxxwCivilDate> {
  factory SxxwCivilDate(int year, int month, int day) {
    if (year < 1 ||
        year > 9999 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > daysInMonth(year, month)) {
      throw ArgumentError('Invalid Gregorian date: $year-$month-$day');
    }
    return SxxwCivilDate._(year, month, day);
  }
  const SxxwCivilDate._(this.year, this.month, this.day);
  final int year, month, day;
  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);
  static int daysInMonth(int year, int month) {
    if (year < 1 || year > 9999 || month < 1 || month > 12) {
      throw ArgumentError('Invalid Gregorian month');
    }
    return switch (month) {
      2 => isLeapYear(year) ? 29 : 28,
      4 || 6 || 9 || 11 => 30,
      _ => 31,
    };
  }

  static int _beforeYear(int year) {
    final y = year - 1;
    return y * 365 + y ~/ 4 - y ~/ 100 + y ~/ 400;
  }

  int get ordinal {
    var result = _beforeYear(year) + day;
    for (var m = 1; m < month; m++) {
      result += daysInMonth(year, m);
    }
    return result;
  }

  /// Monday=0 ... Sunday=6.
  int get weekday => (ordinal - 1) % 7;
  SxxwCivilDate get firstOfMonth => SxxwCivilDate(year, month, 1);
  SxxwCivilDate? shiftedMonth(int amount) {
    final index = (year - 1) * 12 + month - 1 + amount;
    if (index < 0 || index >= 9999 * 12) return null;
    final y = index ~/ 12 + 1, m = index % 12 + 1;
    return SxxwCivilDate(y, m, math.min(day, daysInMonth(y, m)));
  }

  SxxwCivilDate? shiftedDay(int amount) {
    final target = ordinal + amount;
    if (target < 1 || target > _beforeYear(10000)) return null;
    var low = 1, high = 9999;
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (_beforeYear(mid) < target) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    var remaining = target - _beforeYear(low), month = 1;
    while (remaining > daysInMonth(low, month)) {
      remaining -= daysInMonth(low, month++);
    }
    return SxxwCivilDate(low, month, remaining);
  }

  @override
  int compareTo(SxxwCivilDate other) => ordinal.compareTo(other.ordinal);
  bool isBefore(SxxwCivilDate other) => compareTo(other) < 0;
  bool isAfter(SxxwCivilDate other) => compareTo(other) > 0;
  @override
  bool operator ==(Object other) =>
      other is SxxwCivilDate &&
      year == other.year &&
      month == other.month &&
      day == other.day;
  @override
  int get hashCode => Object.hash(year, month, day);
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

@immutable
class SxxwCivilDateRange {
  SxxwCivilDateRange(this.start, this.end) {
    if (start.isAfter(end)) throw ArgumentError('Expected start <= end');
  }
  final SxxwCivilDate start, end;
  bool contains(SxxwCivilDate date) =>
      !date.isBefore(start) && !date.isAfter(end);
  @override
  bool operator ==(Object other) =>
      other is SxxwCivilDateRange && start == other.start && end == other.end;
  @override
  int get hashCode => Object.hash(start, end);
  @override
  String toString() => '$start – $end';
}

@immutable
class SxxwDateConstraints {
  SxxwDateConstraints({
    this.min,
    this.max,
    Iterable<SxxwCivilDate> disabledDates = const [],
  }) : disabledDates = Set.unmodifiable(disabledDates) {
    if (min != null && max != null && min!.isAfter(max!)) {
      throw ArgumentError('Expected minimum date <= maximum date');
    }
  }
  final SxxwCivilDate? min, max;
  final Set<SxxwCivilDate> disabledDates;
  bool allows(SxxwCivilDate date) =>
      (min == null || !date.isBefore(min!)) &&
      (max == null || !date.isAfter(max!)) &&
      !disabledDates.contains(date);
  bool allowsRange(SxxwCivilDateRange range) =>
      allows(range.start) &&
      allows(range.end) &&
      !disabledDates.any(range.contains);
}
