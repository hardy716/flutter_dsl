import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the five Material 3 window size classes are ordered smallest first',
    () {
      expect(WindowSize.values, <WindowSize>[
        WindowSize.compact,
        WindowSize.medium,
        WindowSize.expanded,
        WindowSize.large,
        WindowSize.extraLarge,
      ]);
    },
  );

  test('atLeast is inclusive and ordered', () {
    expect(WindowSize.expanded.atLeast(WindowSize.compact), isTrue);
    expect(WindowSize.expanded.atLeast(WindowSize.expanded), isTrue);
    expect(WindowSize.expanded.atLeast(WindowSize.large), isFalse);
  });

  test('atMost is inclusive and ordered', () {
    expect(WindowSize.expanded.atMost(WindowSize.extraLarge), isTrue);
    expect(WindowSize.expanded.atMost(WindowSize.expanded), isTrue);
    expect(WindowSize.expanded.atMost(WindowSize.medium), isFalse);
  });

  test('atLeast and atMost point in the correct direction, not just a '
      'consistent one', () {
    // The cross-check below (`a.atLeast(b) == b.atMost(a)`) would still pass
    // if both predicates were inverted together. Anchor the direction with
    // the two extremes: compact is never at least extraLarge, and extraLarge
    // is always at least compact.
    expect(WindowSize.compact.atLeast(WindowSize.extraLarge), isFalse);
    expect(WindowSize.extraLarge.atLeast(WindowSize.compact), isTrue);
  });

  test('the predicates agree across every ordered pair', () {
    for (final a in WindowSize.values) {
      for (final b in WindowSize.values) {
        expect(
          a.atLeast(b),
          b.atMost(a),
          reason: '$a.atLeast($b) must equal $b.atMost($a)',
        );
      }
    }
  });
}
