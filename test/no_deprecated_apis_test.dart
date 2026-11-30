import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The members 1.0's CHANGELOG and README promised to remove in 2.0.
///
/// Checked by name rather than by scanning for `@Deprecated(` at large. A
/// blanket ban on that annotation would pass today and then fail the suite
/// the first time 2.x wants to deprecate anything — and deprecate-then-remove
/// is this package's stated migration policy, so the guard would be
/// forbidding the very thing it is modelled on. These names are the actual
/// invariant: they appear nowhere in `lib/` except the four files this task
/// deletes.
///
/// `String.text(...)` is deliberately absent: `text` is too common a word to
/// search for. It is declared in the same file as [_removedIn2]'s
/// `withStyle`, so that entry covers it.
const _removedIn2 = <String>[
  'marginAll',
  'marginSymmetric',
  'marginOnly',
  'withStyle',
  'gapRight',
  'gapLeft',
  'gapBottom',
  'gapTop',
  'ifTrue',
  'ifFalse',
];

void main() {
  test('src/deprecated is gone', () {
    expect(
      Directory('lib/src/deprecated').existsSync(),
      isFalse,
      reason: 'the 0.1.x APIs were promised for removal in 2.0',
    );
  });

  test('no 0.1.x deprecated member survives anywhere in lib/', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final content = entity.readAsStringSync();
      final found = _removedIn2.where(content.contains).toList();
      if (found.isNotEmpty) {
        offenders.add('${entity.path.replaceAll(r'\', '/')}: $found');
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These files still mention a member 1.0 promised to remove in 2.0. '
          'Shipping a major with the promised removals carried over makes the '
          'next removal a second breaking release.',
    );
  });
}
