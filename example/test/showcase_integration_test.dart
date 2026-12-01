// End-to-end verification of the real showcase app, not of the library in
// isolation. Every assertion goes through `main.dart`'s own tree: a
// MaterialApp, a ResponsiveScope installed in `builder`, a
// ResponsiveStatelessWidget page, a TabBarView, and the actual demo cards. If
// the wiring between those is wrong, every unit test in the package can pass
// and this still fails.
//
// Run: cd example && flutter test
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsl_example/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The five classes, each with a width comfortably inside it.
const _cases = <(double, String)>[
  (400, 'compact'),
  (700, 'medium'),
  (1000, 'expanded'),
  (1400, 'large'),
  (1800, 'extraLarge'),
];

/// Sizes the test surface and pumps the real app.
///
/// The surface is deliberately 8000dp tall. The tabs are `ListView`s, so a
/// card only exists once it is inside the viewport; on a short surface half
/// of these assertions would pass for the wrong reason — the widget absent
/// because it was never built, not because the layout chose against it. 4000
/// was the first guess and it was not enough: at 400dp the Responsive tab is
/// taller than that, so the readout card never built and its assertion failed
/// for a reason that had nothing to do with the code under test.
/// Loads the real Roboto so text measures the way it does in an app.
///
/// This is not a nicety. Widget tests default to a test font that draws every
/// glyph as a full-em square, which roughly doubles the width of a string —
/// and that alone made three cards in this app appear to overflow at phone
/// widths. Measured on the untouched source: with the test font, 172.5px,
/// 86.3px and 86.8px over at 320dp; with Roboto, **zero** at 320, 360 and
/// 400dp. The overflow scan below is only meaningful with a real font.
///
/// Returns false when the SDK font cannot be found, so the scan can skip
/// rather than fail for an environmental reason.
Future<bool> _loadRealFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    return false;
  }
  final file = File(
    '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
  );
  if (!file.existsSync()) {
    return false;
  }
  final bytes = file.readAsBytesSync();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  return true;
}

Future<void> _pumpApp(WidgetTester tester, double width) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, 8000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const FlutterDslShowcase());
  await tester.pumpAndSettle();
}

/// The class name in the app bar chip.
///
/// Read from the chip rather than by text search: 'compact' and friends also
/// appear in the code snippets printed on the page.
String _chipLabel(WidgetTester tester) {
  final chip = find.descendant(
    of: find.byType(AppBar),
    matching: find.byType(Chip),
  );
  return tester
      .widget<Text>(
        find.descendant(of: chip, matching: find.byType(Text)).first,
      )
      .data!;
}

/// The two live build tallies, in tree order: class consumer, then width.
List<int> _tallies(WidgetTester tester) {
  final counts = tester
      .widgetList<Text>(find.textContaining(' builds'))
      .map((t) => int.parse(t.data!.split(' ').first))
      .toList();
  expect(
    counts,
    hasLength(2),
    reason: 'the rebuild-race card should contribute exactly two tallies',
  );
  return counts;
}

/// Whether [_loadRealFont] succeeded. Loaded once in `setUpAll`: calling
/// `FontLoader.load()` per test schedules frames that outlive
/// `pumpAndSettle`, which surfaces at teardown as "an animation is still
/// running even after the widget tree was disposed" and fails every test.
bool _hasRealFont = false;

void main() {
  setUpAll(() async {
    _hasRealFont = await _loadRealFont();
  });

  group('the window class resolves end to end', () {
    for (final (width, expected) in _cases) {
      testWidgets('${width.toInt()}dp -> $expected', (tester) async {
        await _pumpApp(tester, width);
        expect(_chipLabel(tester), expected);
      });
    }
  });

  group('Responsive.widget selects exactly one branch', () {
    for (final (width, expected) in _cases) {
      testWidgets('${width.toInt()}dp -> "$expected layout"', (tester) async {
        await _pumpApp(tester, width);

        for (final (_, other) in _cases) {
          expect(
            find.text('$other layout'),
            other == expected ? findsOneWidget : findsNothing,
            reason: other == expected
                ? 'the selected branch must be in the tree'
                : 'an unselected branch must not be constructed',
          );
        }
      });
    }
  });

  group('the visibility extensions follow the window class', () {
    // The card uses visibleFrom(expanded), hiddenFrom(large) and
    // visibleUpTo(medium) on three labels, plus one always-visible control.
    const expected = <String, Set<String>>{
      'compact': {
        'Always visible',
        'Hidden from large',
        'Visible up to medium',
      },
      'medium': {'Always visible', 'Hidden from large', 'Visible up to medium'},
      'expanded': {
        'Always visible',
        'Visible from expanded',
        'Hidden from large',
      },
      'large': {'Always visible', 'Visible from expanded'},
      'extraLarge': {'Always visible', 'Visible from expanded'},
    };
    const all = <String>[
      'Always visible',
      'Visible from expanded',
      'Hidden from large',
      'Visible up to medium',
    ];

    for (final (width, cls) in _cases) {
      testWidgets('$cls shows ${expected[cls]!.length} of 4', (tester) async {
        await _pumpApp(tester, width);
        for (final label in all) {
          final shows = expected[cls]!.contains(label);
          expect(
            find.text(label),
            shows ? findsOneWidget : findsNothing,
            reason: 'at $cls, "$label" should ${shows ? '' : 'not '}show',
          );
        }
      });
    }
  });

  group('the readout card reports the live values', () {
    for (final (width, cls) in _cases) {
      testWidgets('${width.toInt()}dp -> $cls / ${width.toInt()}px', (
        tester,
      ) async {
        await _pumpApp(tester, width);
        expect(find.text('windowSize: $cls'), findsOneWidget);
        expect(find.text('windowWidth: ${width.toInt()}px'), findsOneWidget);
        // breakpointsOf is the only way to read the thresholds in force, and
        // it is the accessor whose stale-read bug this release fixed.
        expect(
          find.text('breakpoints: [600.0, 840.0, 1200.0, 1600.0]'),
          findsOneWidget,
        );
      });
    }
  });

  group('Responsive.bucket answers per class', () {
    // The card maps each class to a column count and draws that many boxes.
    const columns = <String, int>{
      'compact': 1,
      'medium': 2,
      'expanded': 3,
      'large': 4,
      'extraLarge': 6,
    };

    for (final (width, cls) in _cases) {
      testWidgets('$cls -> ${columns[cls]} columns', (tester) async {
        await _pumpApp(tester, width);
        expect(find.text('columns = ${columns[cls]}'), findsOneWidget);
        for (final other in columns.values.toSet()) {
          if (other == columns[cls]) continue;
          expect(find.text('columns = $other'), findsNothing);
        }
      });
    }
  });

  testWidgets('custom breakpoints reclassify the same slot', (tester) async {
    // Two identical 500dp slots, one on Material 3 thresholds and one on a
    // tighter scale. 500dp is below Material 3's 600dp first boundary, and
    // above the custom scale's second (450dp), so the same width must land in
    // two different classes side by side.
    await _pumpApp(tester, 1400);

    expect(find.text('500dp slot is compact'), findsOneWidget);
    expect(find.text('500dp slot is expanded'), findsOneWidget);
    // And neither follows the window, which is `large` here.
    expect(find.text('500dp slot is large'), findsNothing);
  });

  group('onAtLeast and onAtMost both appear and transform', () {
    for (final (width, cls) in _cases) {
      testWidgets(cls, (tester) async {
        await _pumpApp(tester, width);
        // Both labels exist at every class; what changes is the wrapping.
        expect(find.text('onAtLeast: I grow with the class'), findsOneWidget);
        expect(find.text('onAtMost: padded only on compact'), findsOneWidget);
      });
    }
  });

  testWidgets('the live counters diverge inside one class', (tester) async {
    await _pumpApp(tester, 700);
    final before = _tallies(tester);

    // 20 one-pixel frames, every one of them still `medium`.
    for (var i = 1; i <= 20; i++) {
      tester.view.physicalSize = Size(700 + i.toDouble(), 8000);
      await tester.pump();
    }
    final after = _tallies(tester);

    expect(
      after[0] - before[0],
      0,
      reason: 'the class consumer must not rebuild inside one class',
    );
    expect(
      after[1] - before[1],
      greaterThanOrEqualTo(20),
      reason: 'the width consumer must rebuild on every frame',
    );
  });

  testWidgets('crossing a threshold rebuilds the class consumer once', (
    tester,
  ) async {
    await _pumpApp(tester, 830);
    final before = _tallies(tester);

    // 830 -> 835 stays medium; 835 -> 845 crosses into expanded.
    for (final w in <double>[835, 845]) {
      tester.view.physicalSize = Size(w, 8000);
      await tester.pump();
    }
    final after = _tallies(tester);

    expect(
      after[0] - before[0],
      1,
      reason: 'only the frame that changed the class may rebuild it',
    );
  });

  testWidgets('ConstraintScope slots disagree with the window', (tester) async {
    // The window is extraLarge; the two slots are 280dp and 620dp, so neither
    // should agree with it. This is the capability 1.x could not express.
    await _pumpApp(tester, 1800);
    expect(_chipLabel(tester), 'extraLarge');

    await tester.tap(find.text('Layout'));
    await tester.pumpAndSettle();

    final reported = tester
        .widgetList<Text>(find.textContaining('slot class: '))
        .map((t) => t.data!.replaceFirst('slot class: ', ''))
        .toList();

    expect(reported, <String>['compact', 'medium']);
  });

  group('no tab overflows at any width', () {
    // The showcase demonstrates responsive layout, so it laying itself out
    // badly would be a defect in the thing being demonstrated. It does not:
    // with a real font there is no overflow anywhere from 320dp to 2400dp.
    //
    // Keep `_loadRealFont` in front of this. Without it the test font's
    // square glyphs make three cards look broken, and "fixing" them means
    // editing a working app to satisfy a measurement artifact.
    //
    // One test per (width, tab) pair rather than a loop inside one test. A
    // loop has to re-pump the app, which disposes a tab animation in flight;
    // that surfaces at teardown, after any local error handler is restored,
    // and fails the test from outside it. One pump per test has no such
    // problem, and names the failing combination directly.
    const tabs = <String>[
      'Responsive',
      'Styling',
      'Text',
      'Conditional',
      'Layout',
    ];
    // 320dp is the narrowest phone worth supporting; 2400dp a wide monitor.
    const widths = <double>[320, 360, 400, 600, 1000, 1800, 2400];

    for (final width in widths) {
      for (final tab in tabs) {
        testWidgets('$tab at ${width.toInt()}dp', (tester) async {
          if (!_hasRealFont) {
            markTestSkipped('SDK Roboto not found; see _loadRealFont');
            return;
          }

          final overflows = <String>{};
          final others = <String>{};
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            final message = details.exceptionAsString().split('\n').first;
            (message.contains('overflowed') ? overflows : others).add(message);
          };
          try {
            await _pumpApp(tester, width);
            await tester.tap(find.text(tab));
            await tester.pumpAndSettle();
          } finally {
            FlutterError.onError = previous;
          }
          while (tester.takeException() != null) {}

          expect(overflows, isEmpty, reason: '$tab at ${width.toInt()}dp');
          // Partitioned rather than filtered away: an exception thrown deep
          // in a tab that no targeted assertion touches should still fail.
          expect(others, isEmpty, reason: '$tab at ${width.toInt()}dp');
        });
      }
    }
  });
}
