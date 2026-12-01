// 문서 사이트는 브라우저에서만 확인할 수 있지만, 모든 섹션이 모든 창 크기에서,
// 그리고 두 언어 모두에서 예외 없이 렌더되는지는 자동으로 확인할 수 있습니다.
// 라이브 데모가 많은 페이지라 섹션 하나가 특정 폭에서 터지는 것이 가장 그럴듯한
// 실패 모드이고, 영어 문장은 한국어보다 길어서 폭이 좁을 때 먼저 깨집니다.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dsl_docs/doc_widgets.dart';
import 'package:flutter_dsl_docs/l10n.dart';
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

/// 앱바의 언어 메뉴를 열어 하나 고릅니다.
///
/// 메뉴 항목은 그 언어의 이름(한국어, 日本語, …)으로 적혀 있고, 닫힌 버튼에는
/// 두 글자 코드만 보입니다. 그래서 여는 건 코드로, 고르는 건 이름으로 찾습니다.
Future<void> _switchTo(WidgetTester tester, AppLocale locale) async {
  if (locale == AppLocale.ko) return; // 시작 언어
  await tester.tap(find.text(AppLocale.ko.short));
  await tester.pumpAndSettle();
  await tester.tap(find.text(locale.label).last);
  await tester.pumpAndSettle();
}

/// 상주 사이드바는 트리에서 본문보다 앞에, 드로어는 뒤에 있습니다.
Finder _nav(Finder finder, bool permanent) =>
    permanent ? finder.first : finder.last;

/// The version in the package's own `pubspec.yaml`, build metadata stripped.
///
/// Read rather than written down. Three places on this page carry the
/// version — the app bar badge, the footer and the install snippet — and all
/// three were still saying 2.0.0 after 2.1.0 shipped, while the page beside
/// them documented widgets 2.0.0 does not contain. A reader who copied the
/// snippet would not have got them.
final String _packageVersion = () {
  final line = File('../pubspec.yaml')
      .readAsLinesSync()
      .firstWhere((l) => l.startsWith('version:'));
  return line.split(':')[1].trim().split('+').first;
}();

void main() {
  setUpAll(() async {
    _hasRealFont = await _loadRealFont();
  });

  test('섹션 목록이 비어 있지 않고 id가 유일하다', () {
    expect(docSections, isNotEmpty);
    expect(docSections.map((s) => s.id).toSet(), hasLength(docSections.length));
  });

  test('모든 섹션이 어떤 그룹에 속한다', () {
    for (final section in docSections) {
      expect(() => groupOf(section), returnsNormally, reason: section.id);
    }
    expect(
      docGroups.fold<int>(0, (n, g) => n + g.sections.length),
      docSections.length,
    );
  });

  test('라벨이 두 언어 모두에서 서로 충돌하지 않는다', () {
    // 사이드바는 그룹 라벨과 섹션 라벨을 같은 리스트에 세웁니다. 같은 글자가
    // 두 번 나오면 읽는 사람도, find.text 도 어느 쪽인지 알 수 없습니다.
    for (final locale in AppLocale.values) {
      final labels = [
        for (final g in docGroups) g.label.forLocale(locale),
        for (final s in docSections) s.label.forLocale(locale),
      ];
      expect(labels.toSet(), hasLength(labels.length), reason: locale.name);
    }
  });

  test('모든 라벨이 양쪽 언어로 채워져 있다', () {
    for (final locale in AppLocale.values) {
      for (final g in docGroups) {
        expect(g.label.forLocale(locale), isNotEmpty);
      }
      for (final s in docSections) {
        expect(s.label.forLocale(locale), isNotEmpty);
      }
    }
  });

  for (final locale in AppLocale.values) {
    group('모든 섹션이 모든 창 크기에서 렌더된다 (${locale.short})', () {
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
            await _switchTo(tester, locale);
            expect(errors, isEmpty, reason: '언어 전환 직후 ${width.toInt()}dp');
            // 처음 열려 있는 그룹은 첫 섹션의 그룹 하나뿐입니다.
            final opened = <String>{groupOf(docSections.first).id};
            for (final section in docSections) {
              final label = section.label.forLocale(locale);
              final group = groupOf(section);
              // 사이드바가 상주하는 폭에서는 직접, 좁은 폭에서는 드로어를 열어
              // 탭합니다.
              final permanent = width >= 840;
              if (!permanent) {
                await tester.tap(find.byTooltip('Open navigation menu'));
                await tester.pumpAndSettle();
              }
              if (opened.add(group.id)) {
                // 접힌 그룹의 항목은 IgnorePointer 뒤에 있어 탭이 닿지 않습니다.
                await tester.tap(
                  _nav(find.text(group.label.forLocale(locale)), permanent),
                );
                await tester.pumpAndSettle();
              }
              await tester.tap(_nav(find.text(label), permanent));
              await tester.pumpAndSettle();
              expect(
                errors,
                isEmpty,
                reason: '${section.id} at ${width.toInt()}dp (${locale.short})',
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
  }

  testWidgets('사이드바가 그룹과 섹션 두 단으로 서 있다', (tester) async {
    await _pump(tester, 1400);
    for (final group in docGroups) {
      expect(
        find.text(group.label.forLocale(AppLocale.ko)),
        findsWidgets,
        reason: '그룹 헤더 ${group.label.ko}',
      );
      expect(find.byIcon(group.icon), findsWidgets);
    }
    // 1단과 2단이 같은 개수로 서 있으면 사실 평탄한 리스트입니다.
    expect(docGroups.length, lessThan(docSections.length));
  });

  testWidgets('언어 버튼이 본문과 내비게이션을 함께 바꾼다', (tester) async {
    await _pump(tester, 1400);
    final responsive = docGroups[1]; // 반응형 / Responsive

    expect(find.text(responsive.label.ko), findsWidgets);
    expect(find.text(responsive.label.en), findsNothing);

    await _switchTo(tester, AppLocale.en);

    expect(find.text(responsive.label.en), findsWidgets);
    expect(find.text(responsive.label.ko), findsNothing);

    // 닫힌 버튼에는 지금 보고 있는 언어의 코드가 남습니다.
    expect(find.text(AppLocale.en.short), findsOneWidget);
    expect(find.text(AppLocale.ko.short), findsNothing);
  });

  testWidgets('언어 메뉴에 여섯 언어가 모두 그 언어로 적혀 있다', (tester) async {
    await _pump(tester, 1400);
    await tester.tap(find.text(AppLocale.ko.short));
    await tester.pumpAndSettle();
    for (final locale in AppLocale.values) {
      expect(find.text(locale.label), findsWidgets, reason: locale.name);
    }
  });

  testWidgets('그룹은 접혀 있고, 머리줄을 누르면 펼쳐진다', (tester) async {
    await _pump(tester, 1400);
    final open = docGroups.first; // 첫 섹션이 속한 그룹
    final closed = docGroups[1];

    double bodyHeight(DocGroup g) =>
        tester.getSize(find.byKey(ValueKey('nav-body-${g.id}'))).height;

    expect(bodyHeight(open), greaterThan(0));
    expect(bodyHeight(closed), 0, reason: '처음에는 활성 그룹만 열려 있어야 합니다');

    await tester.tap(find.text(closed.label.ko).first);
    await tester.pumpAndSettle();
    expect(bodyHeight(closed), greaterThan(0));
    expect(bodyHeight(open), greaterThan(0), reason: '아코디언이 아니라 독립 토글입니다');

    await tester.tap(find.text(closed.label.ko).first);
    await tester.pumpAndSettle();
    expect(bodyHeight(closed), 0);
  });

  testWidgets('접힌 그룹의 항목은 탭이 닿지 않는다', (tester) async {
    // 높이 0 으로 클립될 뿐 위젯은 살아 있습니다. IgnorePointer 가 없으면
    // 보이지 않는 줄이 눌려 엉뚱한 섹션으로 이동합니다.
    await _pump(tester, 1400);
    final hidden = docGroups[1].sections.first;
    await tester.tap(find.text(hidden.label.ko).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(FilledButton, docSections[1].label.ko),
      findsOneWidget,
      reason: '여전히 첫 섹션에 있어야 합니다 — 다음 버튼이 두 번째 섹션을 가리킵니다',
    );
  });

  testWidgets('선택한 섹션이 본문까지 실제로 바뀐다', (tester) async {
    await _pump(tester, 1400);
    final target = docSections[3];
    await tester.tap(find.text(groupOf(target).label.ko).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(target.label.ko).first);
    await tester.pumpAndSettle();

    // 사이드바 하이라이트가 아니라 본문이 바뀐 것을 봅니다: 페이저의 다음
    // 버튼은 현재 위치에서만 결정됩니다.
    expect(
      find.widgetWithText(FilledButton, docSections[4].label.ko),
      findsOneWidget,
    );

    await _switchTo(tester, AppLocale.en);
    expect(
      find.widgetWithText(FilledButton, docSections[4].label.en),
      findsOneWidget,
      reason: '언어를 바꿔도 같은 섹션에 머물러야 합니다',
    );
  });

  testWidgets('언어를 바꿔도 펼쳐둔 그룹이 닫히지 않는다', (tester) async {
    // 펼침 상태를 라벨로 기억했다면 여기서 전부 닫힙니다.
    await _pump(tester, 1400);
    final group = docGroups[2];
    await tester.tap(find.text(group.label.ko).first);
    await tester.pumpAndSettle();

    double bodyHeight() =>
        tester.getSize(find.byKey(ValueKey('nav-body-${group.id}'))).height;
    final before = bodyHeight();
    expect(before, greaterThan(0));

    await _switchTo(tester, AppLocale.en);
    expect(bodyHeight(), greaterThan(0));
  });

  testWidgets('내비게이션 항목에 세로선이 있고, 선택되면 색이 바뀐다', (tester) async {
    await _pump(tester, 1400);
    final open = docGroups.first; // 처음부터 펼쳐져 있는 그룹
    final selected = open.sections.first;
    final other = open.sections.last;
    expect(selected, isNot(other));

    Color ruleColor(DocSection s) => (tester.widget(
      find.byKey(ValueKey('nav-rule-${s.id}')),
    ) as ColoredBox).color;

    final primary = Theme.of(
      tester.element(find.byKey(ValueKey('nav-item-${selected.id}'))),
    ).colorScheme.primary;

    expect(ruleColor(selected), primary, reason: '선택된 줄의 선');
    expect(ruleColor(other), isNot(primary), reason: '선택되지 않은 줄은 흐린 선이어야 합니다');

    // 다른 항목을 고르면 강조가 따라가야 합니다.
    await tester.tap(find.text(other.label.ko).first);
    await tester.pumpAndSettle();
    expect(ruleColor(other), primary);
    expect(ruleColor(selected), isNot(primary));
  });

  testWidgets('두 줄로 접히는 라벨에서도 세로선이 글자 높이를 따라간다', (tester) async {
    // 형제 Container 에 고정 높이를 주던 버전은 여기서 선이 글자보다
    // 짧아졌습니다. 실측한 조건입니다: 900dp 에서 사이드바는 232px 이고,
    // 스페인어의 'Instalación y configuración' 과 'Visibilidad y
    // transformaciones' 가 두 줄(54px)이 됩니다. 400dp 드로어는 304px 라
    // 어느 언어도 접히지 않으므로, 좁은 창으로는 이걸 잡을 수 없습니다.
    await _pump(tester, 900);
    await _switchTo(tester, AppLocale.es);

    final wrapped = docSections.firstWhere((s) => s.id == 'install');
    final itemHeight = tester
        .getSize(find.byKey(ValueKey('nav-item-${wrapped.id}')))
        .height;
    expect(itemHeight, greaterThan(40), reason: '두 줄로 접혀야 하는 라벨입니다');
    expect(
      tester.getSize(find.byKey(ValueKey('nav-rule-${wrapped.id}'))).height,
      itemHeight,
      reason: '선이 줄 높이를 그대로 따라가야 합니다',
    );

    // 한 줄짜리 항목에서도 같은 불변식이 성립해야 합니다.
    for (final section in docGroups.first.sections) {
      expect(
        tester.getSize(find.byKey(ValueKey('nav-rule-${section.id}'))).height,
        tester.getSize(find.byKey(ValueKey('nav-item-${section.id}'))).height,
        reason: section.id,
      );
    }
  });

  testWidgets('본문은 선택 가능하고, 내비게이션은 아니다', (tester) async {
    // Flutter 웹은 텍스트를 캔버스에 그리므로, SelectionArea 없이는 브라우저가
    // 선택할 DOM 노드가 없습니다. 문서에서 복사가 안 되는 건 사실상 고장입니다.
    await _pump(tester, 1400);
    expect(find.byType(SelectionArea), findsOneWidget);

    final section = docSections.first;
    // 본문의 글은 SelectionArea 안에 있어야 합니다.
    expect(
      find.descendant(
        of: find.byType(SelectionArea),
        matching: find.textContaining('flutter_dsl'),
      ),
      findsWidgets,
    );
    // 사이드바와 앱바는 바깥에 있어야 합니다. 안에 있으면 항목 위에서
    // 드래그할 때 이동이 아니라 글자 선택이 시작됩니다.
    //
    // 첫 그룹의 라벨로는 확인할 수 없습니다. 빵조각이 현재 섹션의 그룹 이름을
    // 본문에 찍기 때문에, 그 글자는 선택 영역 안에 있는 것이 맞습니다.
    // 지금 보고 있지 않은 그룹을 씁니다.
    expect(
      find.descendant(
        of: find.byType(SelectionArea),
        matching: find.text(docGroups[1].label.ko),
      ),
      findsNothing,
      reason: '사이드바 그룹 헤더가 선택 영역 안에 들어왔습니다',
    );
    expect(
      find.descendant(
        of: find.byType(SelectionArea),
        matching: find.byType(AppBar),
      ),
      findsNothing,
    );
    expect(section.id, isNotEmpty);
  });

  testWidgets('코드 블록의 복사 버튼이 실제로 클립보드에 넣는다', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await _pump(tester, 1400);
    // 설치 섹션의 첫 코드 블록은 pubspec 조각입니다.
    await tester.tap(find.text(docSections[1].label.ko).first);
    await tester.pumpAndSettle();

    expect(find.byType(CodeBlock), findsWidgets);
    await tester.tap(find.text('복사').first);
    await tester.pumpAndSettle();

    expect(copied, hasLength(1));
    expect(copied.single, contains('flutter_dsl: ^$_packageVersion'));
    // 누른 뒤에는 상태가 바뀌어야 합니다.
    expect(find.text('복사됨'), findsOneWidget);
  });

  testWidgets('본문은 남은 영역의 가운데가 아니라 왼쪽에서 시작한다', (tester) async {
    // Center 로 두면 1600dp 에서 본문 좌우로 254px 씩 똑같이 비고, 왼쪽에
    // 붙어 있는 사이드바와 합쳐져 페이지가 오른쪽으로 쏠려 보였습니다.
    // 창을 넓혀도 본문의 왼쪽 끝은 그대로여야 합니다.
    Future<Rect> contentRect(double width) async {
      await _pump(tester, width);
      final scroll = find.byType(SingleChildScrollView).first;
      return tester.getRect(
        find.descendant(of: scroll, matching: find.byType(Column)).first,
      );
    }

    final narrow = await contentRect(1400);
    final wide = await contentRect(1800);

    expect(wide.left, narrow.left, reason: '창을 넓혔다고 본문이 오른쪽으로 밀려서는 안 됩니다');
    // 사이드바(272) + 거터(40). 가운데 정렬이면 창 폭에 따라 커집니다.
    expect(narrow.left, lessThan(360));
    expect(wide.width, narrow.width, reason: '본문 폭은 820 에서 고정입니다');
  });

  testWidgets('섹션을 옮겨도 본문이 같은 높이에서 시작한다', (tester) async {
    // Row 의 crossAxisAlignment 기본값이 center 라, 세로로 느슨한 제약을 받은
    // 스크롤 뷰가 내용 높이만큼 줄어든 뒤 가운데에 놓였습니다. 긴 섹션은
    // 뷰포트를 채워 위에서 시작하고 짧은 섹션은 떠서, 페이지를 옮길 때마다
    // 글의 시작 높이가 달라졌습니다. 실측: 900dp 높이에서 sizing 은 top=137,
    // install 은 top=56.
    //
    // 뷰포트가 항상 꽉 차는지도 함께 봅니다. 시작 높이만 보면, 스크롤 뷰가
    // 짧아진 채 위에 붙기만 해도 통과해 버립니다.
    await _pump(tester, 1400);
    final body = tester.getRect(find.byType(Scaffold)).height - kToolbarHeight;

    double? firstTop;
    for (final section in docGroups.first.sections.followedBy([
      docSections.firstWhere((s) => s.id == 'sizing'), // 가장 짧은 섹션
      docSections.firstWhere((s) => s.id == 'perf'), // 가장 긴 섹션
    ])) {
      final group = groupOf(section);
      if (tester.getSize(find.byKey(ValueKey('nav-body-${group.id}'))).height ==
          0) {
        await tester.tap(find.text(group.label.ko).first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(section.label.ko).first);
      await tester.pumpAndSettle();

      final viewport = tester.getRect(find.byType(SingleChildScrollView).first);
      firstTop ??= viewport.top;
      expect(viewport.top, firstTop, reason: '${section.id} 의 시작 높이');
      expect(
        viewport.height,
        moreOrLessEquals(body, epsilon: 1),
        reason: '${section.id} 에서 스크롤 뷰가 본문 영역을 다 채우지 않습니다',
      );
    }
  });

  testWidgets('어느 플랫폼에서나 같은 글꼴로 그려진다', (tester) async {
    // Typography 는 플랫폼마다 다른 패밀리를 고릅니다 — Android 는 Roboto,
    // macOS 는 .AppleSystemUIFont, Windows 는 Segoe UI. 이 페이지에서 잰 모든
    // 폭은 Roboto 기준이었으므로, 고정하지 않으면 나머지 두 곳의 레이아웃은
    // 검증된 적이 없는 셈입니다. 글꼴은 pubspec 에 번들되어 있습니다.
    final widths = <TargetPlatform, double>{};
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      await _pump(tester, 1400);

      final finder = find.textContaining('flutter_dsl').first;
      final style = DefaultTextStyle.of(tester.element(finder)).style
          .merge(tester.widget<Text>(finder).style);
      expect(style.fontFamily, 'Roboto', reason: '$platform');
      widths[platform] = tester.getSize(finder).width;
    }
    debugDefaultTargetPlatformOverride = null;

    // 패밀리 이름만 같고 실제로 다른 글립을 쓰면 폭이 갈립니다.
    expect(
      widths.values.toSet(),
      hasLength(1),
      reason: '플랫폼마다 글자 폭이 다릅니다: $widths',
    );
  });

  testWidgets('데스크톱에서 본문 스크롤바가 하나뿐이다', (tester) async {
    // MaterialScrollBehavior 는 데스크톱(웹 데스크톱 포함)에서 세로 스크롤러
    // 마다 Scrollbar 를 자동으로 붙입니다. 본문을 Scrollbar 로 직접 한 번 더
    // 감싸고 있어서 오른쪽에 두 개가 나란히 섰습니다. 실측: macOS 에서
    // Scrollbar 3 개 / Scrollable 3 개, Android 에서 1 개 — 그 1 개가 저희 것.
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await _pump(tester, 1400);

    final body = find.byType(SingleChildScrollView).first;
    expect(
      find.ancestor(of: body, matching: find.byType(Scrollbar)),
      findsNothing,
      reason: '본문을 Scrollbar 로 직접 감싸면 자동 스크롤바와 둘이 됩니다',
    );
    // 그래도 스크롤바는 보여야 합니다 — 자동으로 붙는 쪽이 하나.
    expect(find.byType(Scrollbar), findsWidgets);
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

  testWidgets('the version on the page matches the package', (tester) async {
    await _pump(tester, 1400);

    expect(
      find.text(_packageVersion),
      findsOneWidget,
      reason: 'the app bar badge must show $_packageVersion',
    );
    expect(
      find.textContaining('flutter_dsl $_packageVersion'),
      findsOneWidget,
      reason: 'the footer must show $_packageVersion',
    );
  });
}
