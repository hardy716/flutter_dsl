import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Captures flutter_dsl's own notices, forwarding everything else onward.
///
/// Filtering keeps an unrelated framework diagnostic from failing these
/// tests, and forwarding keeps framework output visible when one does fail.
List<String> _captureNotices() {
  final notices = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message != null && message.startsWith('flutter_dsl:')) {
      notices.add(message);
    }
    original(message, wrapWidth: wrapWidth);
  };
  addTearDown(() => debugPrint = original);
  return notices;
}

void main() {
  // The flag this guards is library-level state shared by every test in this
  // file, not per-test state the framework resets automatically — without
  // this, only the first test in the file would ever observe the notice.
  setUp(resetLegacyMaterialWarningForTesting);

  testWidgets('warns exactly once on the legacy path', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(
          builder: (context) {
            // Two reads in one build: the notice must still appear once.
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, hasLength(1));
    expect(notices.single, contains('package:flutter/material.dart'));
    expect(notices.single, contains('v2.0'));
    expect(notices.single, contains('migrate_design_widgets'));
  });

  testWidgets('warns on a legacy CupertinoApp too', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy_cupertino.CupertinoApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, hasLength(1));
  });

  testWidgets('stays quiet on the material_ui path', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      modern.MaterialApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, isEmpty);

    // Guard against passing for the wrong reason: a one-shot that was already
    // consumed also yields an empty log. Pumping a legacy app proves the
    // notice was still armed, so the silence above was the modern path's.
    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, hasLength(1));
  });

  testWidgets('a public text extension triggers the notice', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(builder: (context) => 'Heading'.titleLarge(context)),
      ),
    );

    expect(notices, hasLength(1));
  });

  testWidgets(
    'the notice names the library and package the app actually uses',
    (tester) async {
      final notices = _captureNotices();

      await tester.pumpWidget(
        // ignore: deprecated_member_use
        legacy_cupertino.CupertinoApp(
          home: Builder(
            builder: (context) {
              resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
              return const SizedBox();
            },
          ),
        ),
      );

      final notice = notices.single;
      expect(notice, contains('package:flutter/cupertino.dart'));
      expect(notice, contains('flutter pub add cupertino_ui'));
      // A CupertinoApp consumer may never import material.dart, so the notice
      // must not name it at all on this path.
      expect(notice, isNot(contains('package:flutter/material.dart')));
    },
  );

  testWidgets('the notice makes no deprecation claim', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    // package:flutter/material.dart and package:flutter/cupertino.dart were
    // only annotated @Deprecated in Flutter 3.50 — SDK commit b959896321d,
    // which `git tag --contains` places first in 3.50.0 — while pubspec.yaml
    // commits this package to flutter >=3.47.0. An unqualified deprecation
    // claim is therefore false for 3.47 through 3.49, and has shipped wrong
    // in this one string three times.
    //
    // A flat prohibition on purpose. The obvious alternative — require
    // "deprecated" to appear near "3.50" — was tried and was vacuous: the
    // message already says "Flutter 3.50+" in its dart fix clause, so such a
    // check passes however the deprecation claim is worded. If you do want to
    // claim deprecation, name the version it became true and change this test
    // deliberately; having to touch it is the point.
    expect(notices.single.toLowerCase(), isNot(contains('deprecat')));
  });
}
