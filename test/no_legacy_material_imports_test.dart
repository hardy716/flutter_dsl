import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `package:flutter/material.dart` is deprecated as of Flutter 3.50. Reading
/// the ambient Material theme is the only thing flutter_dsl still needs it
/// for, so the import stays confined to the theme resolver — which is also
/// the single file v2.0 edits to drop legacy support.
const _allowedLegacyMaterialImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
  // Removed in Task 6, once this file reads styles through the resolver.
  'lib/src/text_extensions.dart',
};

void main() {
  test('only the theme resolver imports package:flutter/material.dart', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final path = entity.path.replaceAll(r'\', '/');
      if (_allowedLegacyMaterialImports.contains(path)) {
        continue;
      }
      if (entity.readAsStringSync().contains('package:flutter/material.dart')) {
        offenders.add(path);
      }
    }

    expect(offenders, isEmpty);
  });
}
