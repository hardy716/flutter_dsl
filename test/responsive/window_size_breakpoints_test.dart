import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Material 3 defaults are the four documented thresholds', () {
    expect(WindowSizeBreakpoints.material3, <double>[600, 840, 1200, 1600]);
  });

  test('classifies every bucket, and is inclusive at each lower bound', () {
    final cases = <double, WindowSize>{
      0: WindowSize.compact,
      599.9: WindowSize.compact,
      600: WindowSize.medium,
      839.9: WindowSize.medium,
      840: WindowSize.expanded,
      1199.9: WindowSize.expanded,
      1200: WindowSize.large,
      1599.9: WindowSize.large,
      1600: WindowSize.extraLarge,
      4000: WindowSize.extraLarge,
    };
    cases.forEach((width, expected) {
      expect(
        WindowSizeBreakpoints.resolve(width),
        expected,
        reason: '${width}dp should be $expected',
      );
    });
  });

  test('honours custom thresholds', () {
    const custom = <double>[900, 1200, 1500, 1800];
    expect(WindowSizeBreakpoints.resolve(700, custom), WindowSize.compact);
    expect(WindowSizeBreakpoints.resolve(900, custom), WindowSize.medium);
    expect(WindowSizeBreakpoints.resolve(1900, custom), WindowSize.extraLarge);
  });

  test('a non-finite width falls back to compact rather than throwing', () {
    // An unbounded LayoutBuilder constraint yields infinity; classifying it as
    // the narrowest class is safer than crashing a build.
    expect(WindowSizeBreakpoints.resolve(double.infinity), WindowSize.compact);
    expect(WindowSizeBreakpoints.resolve(double.nan), WindowSize.compact);
  });

  test('asserts on a malformed threshold list', () {
    expect(
      () => WindowSizeBreakpoints.resolve(100, const [600, 840]),
      throwsA(isA<AssertionError>()),
    );
    expect(
      () => WindowSizeBreakpoints.resolve(100, const [840, 600, 1200, 1600]),
      throwsA(isA<AssertionError>()),
    );
  });

  test('every class is reachable through the default thresholds', () {
    final reached = <WindowSize>{
      for (final w in <double>[0, 600, 840, 1200, 1600])
        WindowSizeBreakpoints.resolve(w),
    };
    expect(
      reached,
      WindowSize.values.toSet(),
      reason: 'a classifier that cannot produce a class makes it dead',
    );
  });
}
