// 문서 사이트는 브라우저에서만 확인할 수 있지만, 모든 섹션이 모든 창 크기에서
// 예외 없이 렌더되는지는 자동으로 확인할 수 있습니다. 라이브 데모가 많은 페이지라
// 섹션 하나가 특정 폭에서 터지는 것이 가장 그럴듯한 실패 모드입니다.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_dsl_docs/main.dart';
import 'package:flutter_dsl_docs/sections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 다섯 클래스를 각각 대표하는 폭.
const _widths = <(double, String)>[
  (400, 'compact'),
  (700, 'medium'),
  (1000, 'expanded'),
  (1400, 'large'),
  (1800, 'extraLarge'),
];

/// SDK의 실제 Roboto를 로드합니다.
///
/// 필수입니다. 위젯 테스트 기본 폰트는 모든 글자를 1em 정사각형으로 그려 문자열 폭을
/// 약 2배로 만들고, 그 상태로 오버플로를 재면 멀쩡한 레이아웃이 깨진 것처럼 보입니다.
/// 이 패키지의 예제 앱에서 그 때문에 세 카드를 고치려다 만 적이 있습니다.
Future<bool> _loadRealFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return false;
  final file = File(
    '$root/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
  );
  if (!file.existsSync()) return false;
  final bytes = file.readAsBytesSync();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  return true;
}

/// 한 번만 로드합니다. 테스트마다 FontLoader.load()를 부르면 pumpAndSettle보다
/// 오래 사는 프레임이 예약되어 해체 시점에 터집니다.
bool _hasRealFont = false;

Future<void> _pump(WidgetTester tester, double width) async {
  tester.view.devicePixelRatio = 1.0;
  // 세로로 충분히 길게: 섹션이 뷰포트 밖이면 빌드되지 않아, 통과가 아무것도
  // 보장하지 않게 됩니다.
  tester.view.physicalSize = Size(width, 6000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const DocsApp());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    _hasRealFont = await _loadRealFont();
  });

  test('섹션 목록이 비어 있지 않다', () {
    expect(docSections, isNotEmpty);
    expect(docSections.map((s) => s.id).toSet(), hasLength(docSections.length));
  });

  group('모든 섹션이 모든 창 크기에서 렌더된다', () {
    for (final (width, cls) in _widths) {
      testWidgets('$cls (${width.toInt()}dp)', (tester) async {
        if (!_hasRealFont) {
          markTestSkipped('SDK Roboto 없음 — _loadRealFont 참고');
          return;
        }
        final errors = <String>{};
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          final message = details.exceptionAsString().split('\n').first;
          // 탭 전환 애니메이션이 트리 폐기 후까지 남는 것은 이 테스트 자신의
          // 산물입니다.
          if (message.contains('animation is still running')) return;
          errors.add(message);
        };
        try {
          await _pump(tester, width);
          for (final section in docSections) {
            // 사이드바가 상주하는 폭에서는 직접, 좁은 폭에서는 드로어를 열어
            // 탭합니다.
            if (width >= 840) {
              await tester.tap(find.text(section.label).first);
            } else {
              await tester.tap(find.byTooltip('Open navigation menu'));
              await tester.pumpAndSettle();
              await tester.tap(find.text(section.label).last);
            }
            await tester.pumpAndSettle();
            expect(
              errors,
              isEmpty,
              reason: '${section.id} at ${width.toInt()}dp',
            );
          }
        } finally {
          FlutterError.onError = previous;
        }
        while (tester.takeException() != null) {}
        expect(errors, isEmpty);
      });
    }
  });

  testWidgets('앱바의 윈도우 클래스 칩이 실제 클래스를 표시한다', (tester) async {
    for (final (width, cls) in _widths) {
      await _pump(tester, width);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(cls)),
        findsOneWidget,
        reason: '${width.toInt()}dp 에서 $cls 를 표시해야 합니다',
      );
    }
  });

  testWidgets('사이드바는 expanded 이상에서만 상주한다', (tester) async {
    // compact / medium 에서는 드로어로 접히므로 본문과 나란히 있으면 안 됩니다.
    await _pump(tester, 700);
    expect(find.byType(Drawer), findsNothing); // 닫혀 있음
    expect(find.byTooltip('Open navigation menu'), findsOneWidget);

    await _pump(tester, 1400);
    expect(find.byTooltip('Open navigation menu'), findsNothing);
  });
}
