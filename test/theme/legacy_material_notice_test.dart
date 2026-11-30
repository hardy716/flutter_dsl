import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Captures everything the resolver prints during a test.
List<String> _captureDebugPrint() {
  final logs = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
  addTearDown(() => debugPrint = original);
  return logs;
}

void main() {
  setUp(resetLegacyMaterialWarningForTesting);

  testWidgets('warns exactly once on the legacy path', (tester) async {
    final logs = _captureDebugPrint();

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

    expect(logs, hasLength(1));
    expect(logs.single, contains('package:flutter/material.dart'));
    expect(logs.single, contains('v2.0'));
    expect(logs.single, contains('migrate_design_widgets'));
  });

  testWidgets('warns on a legacy CupertinoApp too', (tester) async {
    final logs = _captureDebugPrint();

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

    expect(logs, hasLength(1));
  });

  testWidgets('stays quiet on the material_ui path', (tester) async {
    final logs = _captureDebugPrint();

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

    expect(logs, isEmpty);
  });
}
