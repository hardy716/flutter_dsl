import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Nothing in `lib/` may import `package:flutter/material.dart` or
/// `package:flutter/cupertino.dart`. 2.0 reads themes only from
/// `package:material_ui`, so the allowlist that used to carve out the theme
/// resolver is empty and stays empty.
const _allowedLegacyMaterialImports = <String>{};

/// The in-framework design libraries Flutter 3.50 deprecated in favor of
/// `package:material_ui` / `package:cupertino_ui`.
///
/// The analyzer does flag stray imports of these — but only where they are not
/// suppressed, and the theme resolver suppresses them by necessity. A guard
/// that reads bytes survives `// ignore:` comments; the analyzer signal does
/// not.
const _legacyDesignLibraries = <String>{
  'package:flutter/material.dart',
  'package:flutter/cupertino.dart',
};

/// Needles matching a real `import` or `export` directive whose URI starts
/// with [uriPrefix].
///
/// Matching the directive rather than the bare path is what keeps a mention
/// of the same library in prose or a doc comment from tripping the guard —
/// and, more importantly, from satisfying it: the theme resolver names both
/// deprecated libraries in its own documentation, which made a substring
/// check pass even with every import removed. Both quote forms are matched
/// because Dart accepts either.
Set<String> _directiveNeedles(String uriPrefix) => {
  "import '$uriPrefix",
  'import "$uriPrefix',
  "export '$uriPrefix",
  'export "$uriPrefix',
};

bool _hasDirectiveFor(String content, Iterable<String> uriPrefixes) =>
    uriPrefixes.any(
      (prefix) => _directiveNeedles(prefix).any(content.contains),
    );

/// `package:material_ui` is not deprecated, so the analyzer will never flag a
/// stray import of it. Confining it to the resolver anyway is what keeps
/// dropping legacy Material support in v2.0 a single-file edit.
///
/// This holds the same single path as [_allowedLegacyMaterialImports] today,
/// but the two lists diverge at v2.0: the legacy list empties out while this
/// one stays populated, since the resolver keeps importing material_ui
/// forever. Keep them as separate sets rather than merging them.
const _allowedMaterialUiImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
};

void main() {
  test('no lib/ file outside the allowlist imports a deprecated design library', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final path = entity.path.replaceAll(r'\', '/');
      if (_allowedLegacyMaterialImports.contains(path)) {
        continue;
      }
      if (_hasDirectiveFor(entity.readAsStringSync(), _legacyDesignLibraries)) {
        offenders.add(path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These lib/ files import a deprecated in-framework design library '
          '(package:flutter/material.dart or package:flutter/cupertino.dart).\n'
          'If the file uses no Material symbols, import '
          'package:flutter/widgets.dart instead.\n'
          'If it genuinely needs the ambient Material theme, route it through '
          'lib/src/theme/material_theme_resolver.dart — the one file allowed '
          'to import a Material library, so dropping legacy support in v2.0 '
          'stays a single-file edit.',
    );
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
      if (_hasDirectiveFor(entity.readAsStringSync(), const {
        'package:material_ui/',
      })) {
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

  test('the barrel does not export the Material-importing resolver', () {
    final barrel = File('lib/flutter_dsl.dart').readAsStringSync();

    expect(
      _hasDirectiveFor(barrel, const {'src/theme/'}),
      isFalse,
      reason:
          'lib/flutter_dsl.dart exports the theme resolver. That would '
          'publish TextThemeSlot as public API and '
          'make this release a breaking major instead of a minor. The '
          'resolver is an implementation detail; keep src/theme/ private.',
    );
  });

  test('nothing under lib/src re-exports, so the barrel is the whole surface', () {
    // Leading whitespace before a directive is legal Dart, and an indented
    // `export` evaded the anchored form entirely — it compiled, reached the
    // public barrel, and left all five guards green. The four import guards
    // are immune because they use unanchored substring matching; only this
    // one needed the tolerance.
    final exportDirective = RegExp('^[ \t]*export [\'"]', multiLine: true);
    final offenders = <String>[];

    for (final entity in Directory('lib/src').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      if (exportDirective.hasMatch(entity.readAsStringSync())) {
        offenders.add(entity.path.replaceAll(r'\', '/'));
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These files under lib/src/ re-export something, which means '
          "lib/flutter_dsl.dart's export list is no longer the whole public "
          'surface. A file could then publish '
          'lib/src/theme/material_theme_resolver.dart without the barrel ever '
          'mentioning it — exposing TextThemeSlot as '
          'API and turning a minor release into a breaking major, with the '
          'barrel guard above none the wiser. Export only from '
          'lib/flutter_dsl.dart.',
    );
  });
}
