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

/// `package:material_ui` is not deprecated, so the analyzer will never flag a
/// stray import of it. Confining it to the resolver anyway is what keeps
/// dropping legacy Material support in v2.0 a single-file edit.
const _allowedMaterialUiImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
};

void main() {
  test('no lib/ file outside the allowlist imports package:flutter/material.dart', () {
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

    expect(
      offenders,
      isEmpty,
      reason:
          'These lib/ files import the deprecated package:flutter/material.dart.\n'
          'If the file uses no Material symbols, import '
          'package:flutter/widgets.dart instead.\n'
          'If it genuinely needs the ambient Material theme, route it through '
          'lib/src/theme/material_theme_resolver.dart — the one file allowed '
          'to import a Material library, so dropping legacy support in v2.0 '
          'stays a single-file edit.',
    );
  });

  test('no allowlist entry outlives its need for legacy Material', () {
    for (final allowed in _allowedLegacyMaterialImports) {
      final file = File(allowed);
      if (!file.existsSync()) {
        // Not yet created; the entry is reserved for it by design.
        continue;
      }
      expect(
        file.readAsStringSync().contains('package:flutter/material.dart'),
        isTrue,
        reason:
            '$allowed no longer imports legacy Material — drop it from '
            '_allowedLegacyMaterialImports so the guard covers it again.',
      );
    }
  });

  test('no lib/ file outside the allowlist imports package:material_ui', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final path = entity.path.replaceAll(r'\', '/');
      if (_allowedMaterialUiImports.contains(path)) {
        continue;
      }
      if (entity.readAsStringSync().contains('package:material_ui/')) {
        offenders.add(path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These lib/ files import package:material_ui directly. Route '
          'ambient-theme reads through '
          'lib/src/theme/material_theme_resolver.dart instead, so the Material '
          'dependency stays confined to one file.',
    );
  });
}
