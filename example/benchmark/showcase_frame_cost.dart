// Frame cost of resizing the real showcase app. A benchmark, not a test: it
// lives outside `example/test/` so `flutter test` does not run a wall-clock
// assertion as part of the suite.
//
//     flutter test benchmark/showcase_frame_cost.dart     (from example/)
//
// This answers a different question from the package's own
// `benchmark/responsive_rebuild_benchmark.dart`. That one isolates build and
// notify work on a tree whose layout is trivial, and reports the full size of
// the saving. This one measures a real app, where a window resize forces a
// layout pass over the visible tree whether or not any widget rebuilds — so
// the saving is a share of the frame rather than the whole of it.
//
// Measured on this app, JIT and headless with no raster. Six A/B pairs run
// alternately — A, then the edit, then B, then revert — because a single
// A-block followed by a single B-block put the whole of A's process warm-up
// into the comparison and made the first run read two to three times high.
// Medians of six, with the spread, since a single run varies by 10-15%:
//
//   scenario                 2.1.0    1.x shape   ratio (median, range)
//   idle, no resize          135 us     128 us    0.91x  (0.81-1.86)
//   inside one class       3,282 us   4,772 us    1.36x  (1.08-1.88)
//   crossing a threshold   4,376 us   4,400 us    0.95x  (0.55-1.30)
//   full drag 500->1700dp  2,316 us   4,329 us    1.67x  (1.29-2.12)
//
// The "1.x shape" column is this same app with one line of the library
// changed: `ResponsiveModel.updateShouldNotifyDependent` returning `true`, so
// every consumer rebuilds on every frame the way reading `MediaQuery`
// directly would. To reproduce, make that edit and re-run.
//
// These numbers are not comparable row-for-row with the 2.0 ones they replace.
// The benchmark measures *this app*, and 2.1.0 added two sections to the
// example's Responsive tab, `ResponsiveGrid` and `TwoPane`. More consumers on
// the page means the "1.x shape" arm does more extra work, which is why the
// full-drag ratio moved from 1.27x to 1.67x. The mechanism is unchanged: the
// app under test grew, the library did not get faster. Re-measure after any
// change to the showcase instead of carrying an old ratio forward.
//
// How to read it:
//
//   - Inside one class, ~1.4x. That is the aspect split doing its job.
//   - Crossing a threshold, no measurable difference — the range straddles
//     1.0. Correct: both configurations rebuild everything on the frame that
//     changes the class, so there is nothing to save.
//   - Idle, also no measurable difference, and a wide range. Nothing notifies
//     when nothing resizes, so there is nothing to tell apart.
//   - A whole drag, ~1.7x, and every one of the six pairs agreed on the
//     direction. This is the honest end-to-end figure for an app of this
//     shape, and it is a property of the shape rather than of the version.
//
// That 1.7x is still well below the 3.6x the package's own
// `benchmark/responsive_rebuild_benchmark.dart` reports, and the gap is not a
// contradiction. That benchmark isolates build-and-notify work on a tree
// whose layout is trivial, so the saving is the whole of the frame. Here a
// window resize forces a layout pass over the visible tree whether or not a
// single widget rebuilds, and layout is most of the cost. The rebuild *count*
// is exactly zero either way — `test/responsive/rebuild_cost_test.dart` pins
// that — but the share of the frame it accounts for is a minority in a real
// app. Quote 1.7x for "what a user feels on this app", 3.6x for "what the
// mechanism saves where it is the bottleneck", and never one for the other.
//
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_dsl_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the SDK's Roboto so text measures the way it does in an app.
///
/// The default test font draws every glyph as a full-em square, which roughly
/// doubles string widths and therefore changes how much of the app lays out
/// per frame. Timing it with that font measures the wrong app.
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

/// Pumps one frame per entry in [widths] and returns the mean microseconds.
///
/// Every width is pumped once before timing starts. Without that the first
/// pass reads roughly twice as high — 4,539 us against 2,255 us measured —
/// because it is paying for JIT and first-layout costs, not for the thing
/// being compared.
Future<double> _usPerFrame(
  WidgetTester tester, {
  required List<double> widths,
}) async {
  for (final width in widths) {
    tester.view.physicalSize = Size(width, 2000);
    await tester.pump();
  }
  final sw = Stopwatch()..start();
  for (final width in widths) {
    tester.view.physicalSize = Size(width, 2000);
    await tester.pump();
  }
  sw.stop();
  return sw.elapsedMicroseconds / widths.length;
}

void main() {
  late bool hasFont;
  setUpAll(() async {
    // Once, not per test: a per-test FontLoader.load() schedules frames that
    // outlive pumpAndSettle and resurface at teardown.
    hasFont = await _loadRealFont();
  });

  testWidgets('resizing the showcase', (tester) async {
    if (!hasFont) {
      markTestSkipped('SDK Roboto not found; see _loadRealFont');
      return;
    }
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(700, 2000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const FlutterDslShowcase());
    await tester.pumpAndSettle();

    // Burn one full pass before measuring anything. Without it whichever
    // scenario runs first absorbs process-wide JIT cost and reads about
    // twice as high as it does on a second pass.
    await _usPerFrame(
      tester,
      widths: List<double>.generate(60, (i) => 600 + i * 10.0),
    );

    final idle = await _usPerFrame(
      tester,
      widths: List<double>.filled(60, 700),
    );
    // 700..759 is entirely inside `medium` (600-839).
    final within = await _usPerFrame(
      tester,
      widths: List<double>.generate(60, (i) => 700 + i.toDouble()),
    );
    // 820 and 860 sit either side of the 840dp boundary.
    final crossing = await _usPerFrame(
      tester,
      widths: List<double>.generate(60, (i) => i.isEven ? 820 : 860),
    );
    // The shape a user actually produces: one slow drag across the range,
    // 241 frames of which 4 cross a threshold.
    final drag = await _usPerFrame(
      tester,
      widths: List<double>.generate(241, (i) => 500 + i * 5.0),
    );

    for (final (label, us) in <(String, double)>[
      ('idle, no resize            ', idle),
      ('inside one class           ', within),
      ('crossing a threshold       ', crossing),
      ('full drag, 500 -> 1700dp   ', drag),
    ]) {
      print('$label ${us.toStringAsFixed(0)} us/frame');
    }
  });
}
