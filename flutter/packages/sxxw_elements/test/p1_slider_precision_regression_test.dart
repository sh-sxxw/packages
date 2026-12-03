import 'package:flutter_test/flutter_test.dart';
import 'package:sxxw_elements/sxxw_elements.dart';

const epsilon = 2.220446049250313e-16;

void main() {
  test('continuous smallest positive interval moves in both directions', () {
    final scale = SxxwSliderScale(min: 0, max: double.minPositive);
    expect(scale.adjacent(0, 1), double.minPositive);
    expect(scale.adjacent(double.minPositive, -1), 0);
    expect(scale.adjacent(double.minPositive, 1), double.minPositive);
    expect(scale.adjacent(0, -1), 0);
    expect(scale.adjacent(0, 0), 0);
  });

  test(
    'continuous multiple-ULP intervals visit neighbors rather than skip to endpoints',
    () {
      final positive = SxxwSliderScale(min: 1, max: 1 + 4 * epsilon);
      expect(positive.adjacent(1, 1), 1 + epsilon);
      expect(positive.adjacent(1 + epsilon, 1), 1 + 2 * epsilon);
      expect(positive.adjacent(1 + 4 * epsilon, -1), 1 + 3 * epsilon);
      final negative = SxxwSliderScale(min: -1 - 4 * epsilon, max: -1);
      expect(negative.adjacent(-1, -1), -1 - epsilon);
      expect(negative.adjacent(-1 - 4 * epsilon, 1), -1 - 3 * epsilon);
    },
  );

  test(
    'continuous smallest interval crosses negative values and signed zero',
    () {
      final scale = SxxwSliderScale(min: -double.minPositive, max: 0);
      expect(scale.adjacent(-double.minPositive, 1), 0);
      expect(scale.adjacent(0, -1), -double.minPositive);
    },
  );

  test(
    'sub-ULP discrete grids with infinite quotients still move by a representable neighbor',
    () {
      final scale = SxxwSliderScale(min: 0, max: 1, step: double.minPositive);
      expect(scale.normalize(.5), .5);
      expect(scale.adjacent(.5, 1), .5000000000000001);
      expect(scale.adjacent(.5, -1), .49999999999999994);
      expect(scale.adjacent(1, -1), .9999999999999999);
      expect(scale.adjacent(0, 1), double.minPositive);
    },
  );

  test(
    'small finite domains preserve an ordinary grid and upward midpoint ties',
    () {
      final scale = SxxwSliderScale(min: 0, max: 1e-20, step: 3e-21);
      expect(scale.normalize(4.5e-21), 6e-21);
      expect(scale.normalize(4.4e-21), 3e-21);
      expect(scale.normalize(scale.normalize(4.5e-21)), 6e-21);
      expect(scale.adjacent(9e-21, 1), 1e-20);
      expect(scale.adjacent(1e-20, -1), 9e-21);
    },
  );

  test(
    'negative decimal grids remain exactly idempotent after normalization',
    () {
      for (final minimum in [-10.0, -3.5, -1.0, -.7]) {
        for (final step in [.1, .2, .3, .05, .07]) {
          final scale = SxxwSliderScale(min: minimum, max: 2, step: step);
          for (var sample = 0; sample <= 120; sample++) {
            final input = minimum + (2 - minimum) * sample / 120;
            final once = scale.normalize(input);
            expect(
              scale.normalize(once),
              once,
              reason: 'min=$minimum step=$step input=$input once=$once',
            );
          }
        }
      }
    },
  );
  test('fraction endpoints are exact on a highly asymmetric domain', () {
    for (final step in <double?>[null, 3]) {
      final scale = SxxwSliderScale(min: -1e20, max: 1, step: step);
      expect(scale.fromFraction(0), -1e20);
      expect(scale.fromFraction(1), 1);
    }
  });

  test('a short tail remains adjacent to the last grid point', () {
    const max = 9.000000000000002;
    final scale = SxxwSliderScale(min: 0, max: max, step: 3);
    expect(scale.adjacent(max, -1), 9);
    expect(scale.adjacent(9, 1), max);
  });

  test('tail adjacency compares values whose rounded quotients match', () {
    final scale = SxxwSliderScale(min: -1e20, max: 1, step: 1e20);
    expect(scale.adjacent(1, -1), 0);
    expect(scale.adjacent(0, 1), 1);
  });

  test('adjacency checks rounded grid points around the quotient', () {
    const current = 2251799813685248.0;
    final integers = SxxwSliderScale(max: current + 10, step: 1);
    expect(integers.adjacent(current, -1), current - 1);
    expect(integers.adjacent(current, 1), current + 1);

    const min = 1.5;
    final dense = SxxwSliderScale(
      min: min,
      max: min + 10 * epsilon,
      step: 1.25 * epsilon,
    );
    expect(dense.adjacent(min + 2 * epsilon, 1), min + 4 * epsilon);
    expect(dense.adjacent(min + 4 * epsilon, -1), min + 2 * epsilon);
  });
  test('wide grid skips rounded-back candidates before floating fallback', () {
    final scale = SxxwSliderScale(min: -1e16, max: 1, step: .01);
    expect(scale.adjacent(.01816681711721685, -1), .008166817117216847);
    expect(scale.adjacent(.038166817117216846, 1), .04816681711721685);
  });

  test(
    'wide discrete domain retains the local grid past exact integer indexes',
    () {
      final scale = SxxwSliderScale(min: -1e16, max: 1, step: .01);
      const lower = -.001833182882783153;
      const upper = .008166817117216847;
      expect(scale.normalize(0), lower);
      expect(scale.normalize(lower), lower);
      expect(scale.adjacent(lower, 1), upper);
      expect(scale.adjacent(upper, -1), lower);
    },
  );
}
