// The README and the changelog name test files as the thing that holds each
// claim up. One of those names was wrong — `test/styling/box_node_count_test
// .dart` never existed; the file is `node_cost_test.dart`. A reader following
// it finds nothing, and the claim is unbacked as far as they can tell.
//
// Only the top changelog section is checked. Entries for past releases name
// files that existed at the time and have since been deleted, which is what a
// changelog is for; holding those to the current tree would be wrong.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `path/to/file.dart` inside backticks.
final _pathPattern = RegExp(
  r'`((?:test|lib|benchmark|example)/[\w./-]+\.dart)`',
);

Set<String> _referencedIn(String text) =>
    _pathPattern.allMatches(text).map((m) => m.group(1)!).toSet();

void main() {
  test('README.md only points at files that exist', () {
    final referenced = _referencedIn(File('README.md').readAsStringSync());
    expect(referenced, isNotEmpty, reason: 'README 가 아무 파일도 참조하지 않습니다');
    expect(
      referenced.where((p) => !File(p).existsSync()).toList()..sort(),
      isEmpty,
      reason: 'README 가 없는 파일을 가리킵니다',
    );
  });

  test(
    'the changelog entry being released only points at files that exist',
    () {
      final lines = File('CHANGELOG.md').readAsLinesSync();
      final headings = <int>[
        for (var i = 0; i < lines.length; i++)
          if (lines[i].startsWith('## ')) i,
      ];
      expect(headings.first, 0, reason: '첫 줄이 버전 제목이어야 합니다');
      final current = lines.sublist(headings.first, headings[1]).join('\n');

      // No isNotEmpty here, unlike the README: a docs-only release
      // legitimately names no test file. What matters is that the ones it
      // does name resolve.
      final referenced = _referencedIn(current);
      expect(
        referenced.where((p) => !File(p).existsSync()).toList()..sort(),
        isEmpty,
        reason: '현재 릴리스 항목이 없는 파일을 가리킵니다',
      );
    },
  );
}
