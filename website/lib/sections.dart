// 반응형 기능 섹션과, 사이드바가 쓰는 2단 구조.
//
// 모든 데모는 라이브입니다: 창을 줄이면 페이지가 반응합니다. 문서가 설명하는
// 패키지를 그대로 쓰고 있기 때문입니다.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';
import 'l10n.dart';
import 'sections_api.dart';

/// 사이드바의 한 항목.
class DocSection {
  const DocSection({
    required this.id,
    required this.label,
    required this.build,
  });

  final String id;
  final L label;
  final Widget Function(BuildContext context) build;
}

/// 사이드바의 한 그룹. 2단 내비게이션의 1단이고, 접히고 펼쳐집니다.
class DocGroup {
  const DocGroup({
    required this.id,
    required this.label,
    required this.icon,
    required this.sections,
  });

  /// 펼침 상태를 기억하는 키. 라벨은 언어에 따라 바뀌므로 쓸 수 없습니다 —
  /// 언어를 바꾸면 열어둔 그룹이 전부 닫히게 됩니다.
  final String id;
  final L label;
  final IconData icon;
  final List<DocSection> sections;
}

/// 15개 섹션을 6개 그룹으로. 플랫 리스트였던 것이 내용이 적어서가 아니라
/// 만들기 쉬웠기 때문이었고, 내용은 원래 이렇게 묶입니다.
final docGroups = <DocGroup>[
  DocGroup(
    id: 'start',
    label: const L('시작', 'Getting started'),
    icon: Icons.play_arrow_outlined,
    sections: [
      DocSection(
        id: 'overview',
        label: const L('개요', 'Overview'),
        build: _overview,
      ),
      DocSection(
        id: 'install',
        label: const L('설치와 설정', 'Install & set up'),
        build: _start,
      ),
    ],
  ),
  DocGroup(
    id: 'responsive',
    label: const L('반응형', 'Responsive'),
    icon: Icons.aspect_ratio_outlined,
    sections: [
      DocSection(
        id: 'windowsize',
        label: const L.same('WindowSize'),
        build: _windowSize,
      ),
      DocSection(
        id: 'facade',
        // 그룹 이름(영문 'Responsive')과 같은 라벨을 쓰면 사이드바에 같은 글자가
        // 두 줄 연속으로 서고, 빵조각이 'Responsive › Responsive'가 됩니다.
        label: const L('Responsive 파사드', 'Responsive facade'),
        build: _facade,
      ),
      DocSection(
        id: 'visibility',
        label: const L('가시성과 변환', 'Visibility & transforms'),
        build: _visibility,
      ),
      DocSection(
        id: 'constraint',
        label: const L.same('ConstraintScope'),
        build: _constraint,
      ),
      DocSection(id: 'perf', label: const L('성능', 'Performance'), build: _perf),
    ],
  ),
  DocGroup(
    id: 'styling',
    label: const L('스타일링', 'Styling'),
    icon: Icons.palette_outlined,
    sections: [
      DocSection(id: 'text', label: const L('텍스트', 'Text'), build: textSection),
      DocSection(
        id: 'layout',
        label: const L('레이아웃과 여백', 'Layout & spacing'),
        build: layoutSection,
      ),
      DocSection(
        id: 'sizing',
        label: const L('크기', 'Sizing'),
        build: sizingSection,
      ),
      DocSection(
        id: 'decoration',
        label: const L('장식 · .box', 'Decoration · .box'),
        build: decorationSection,
      ),
    ],
  ),
  DocGroup(
    id: 'utilities',
    label: const L('유틸리티', 'Utilities'),
    icon: Icons.handyman_outlined,
    sections: [
      DocSection(
        id: 'collection',
        label: const L('컬렉션과 간격', 'Collections & gaps'),
        build: collectionSection,
      ),
      DocSection(
        id: 'conditional',
        label: const L('조건부', 'Conditionals'),
        build: conditionalSection,
      ),
    ],
  ),
  DocGroup(
    id: 'design-system',
    label: const L('디자인 시스템', 'Design system'),
    icon: Icons.category_outlined,
    sections: [
      DocSection(
        id: 'tokens',
        label: const L('토큰과 카탈로그', 'Tokens & catalog'),
        build: tokensSection,
      ),
    ],
  ),
  DocGroup(
    id: 'upgrading',
    label: const L('업그레이드', 'Upgrading'),
    icon: Icons.swap_horiz_outlined,
    sections: [
      DocSection(
        id: 'migrate',
        label: const L('1.x에서 2.0으로', '1.x to 2.0'),
        build: _migrate,
      ),
    ],
  ),
];

/// 그룹을 펼친 평탄한 목록. 이전/다음 이동과 테스트가 씁니다.
final docSections = <DocSection>[for (final g in docGroups) ...g.sections];

/// 섹션이 속한 그룹.
DocGroup groupOf(DocSection section) =>
    docGroups.firstWhere((g) => g.sections.contains(section));

// ---------------------------------------------------------------- overview

Widget _overview(BuildContext context) => [
  const DocHeading(
    L('개요', 'Overview'),
    subtitle: L(
      '기기 이름을 버리고 Material 3 창 크기 클래스로 갔습니다.',
      'Device names are gone; Material 3 window size classes took their '
          'place.',
    ),
  ),
  const DocText(
    L(
      '1.x는 mobile / tablet / desktop 세 가지로 분기했습니다. Flutter 공식 '
          '가이드는 "device type and app window size aren\'t really strongly '
          'connected"이라고 명시하고 기기 종류를 검사하는 코드를 쓰지 말라고 '
          '경고합니다. 더 결정적인 건 세 개의 이름으로는 medium과 expanded의 차이를 '
          '표현할 방법이 아예 없었다는 점입니다 — 그런데 그 구분이 Material 3 '
          '윈도우잉이 추가하는 핵심입니다.',
      '1.x branched three ways: mobile, tablet, desktop. Official Flutter '
          'guidance is explicit that "device type and app window size '
          'aren\'t really strongly connected", and warns against checking '
          'what kind of device you are on. More decisively, three names '
          'could not express the difference between medium and expanded at '
          'all — and that distinction is exactly what Material 3 windowing '
          'adds.',
    ),
  ),
  const Callout(
    L(
      '1.x 코드에서 WindowSize.expanded와 extraLarge는 분류기가 만들어내는 곳에만 '
          '등장하고 소비하는 곳이 한 군데도 없었습니다. 패키지가 스스로 차별점이라고 '
          '내세운 것을 자기 DSL로는 쓸 수 없는 상태였습니다. 그게 2.0이 존재하는 '
          '이유입니다.',
      'Measured on the 1.x source: expanded and extraLarge appeared only '
          'where the classifier produced them, and nowhere that consumed '
          'them. The package could not express, through its own DSL, the '
          'thing it advertised as its differentiator. That is why 2.0 '
          'exists.',
    ),
    tone: CalloutTone.measured,
    title: L('측정으로 확인한 출발점', 'The measured starting point'),
  ),
  const DocSubheading(L('이 페이지에 대하여', 'About this page')),
  const DocText(
    L(
      '이 문서는 Flutter로 만들어 웹으로 빌드했고, flutter_dsl을 의존성으로 씁니다. '
          '좌측 내비게이션이 접히는 방식, 아래 모든 데모가 반응하는 방식, 코드와 결과가 '
          '나란히 놓이는지 위아래로 쌓이는지까지 전부 이 패키지가 결정합니다. 창 너비를 '
          '직접 바꿔 보세요 — 설명이 아니라 실행 결과입니다.',
      'This site is a Flutter app compiled to the web, and it depends on '
          'flutter_dsl. Whether the sidebar stays or collapses, how every '
          'demo below reacts, whether code sits beside its result or above '
          'it — the package decides all of it. Resize the window: none of '
          'this is a description, it is the running thing.',
    ),
  ),
  _windowClassReadout(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

/// 세 가지 읽기를 한 자리에서 보여주는 라이브 리드아웃.
Widget _windowClassReadout(BuildContext context) => LiveDemo(
  code: const L.same(
    'final size = context.windowSize;   // 클래스에 의존 / depends on the class\n'
    'final width = context.windowWidth; // 너비에 의존 / depends on the width\n'
    'final bp = ResponsiveModel.breakpointsOf(context);',
  ),
  caption: const L(
    '창을 좁히거나 넓히면 세 값이 각각 다른 빈도로 바뀝니다.',
    'Narrow or widen the window: the three values change at three different '
        'rates.',
  ),
  child: Builder(
    builder: (c) => [
      Row(
        children: [
          const WindowClassChip(),
          const Spacing(w: 10),
          Builder(
            builder: (c2) =>
                'windowWidth: ${c2.windowWidth.toInt()}dp'.bodyMedium(c2),
          ),
        ],
      ),
      Builder(
        builder: (c2) => 'breakpoints: ${ResponsiveModel.breakpointsOf(c2)}'
            .bodySmall(c2)
            .textColor(Theme.of(c2).colorScheme.onSurfaceVariant),
      ),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
  ),
);

// ------------------------------------------------------------------- start

Widget _start(BuildContext context) => [
  const DocHeading(
    L('설치와 설정', 'Install & set up'),
    subtitle: L(
      '스코프 하나를 앱 루트에 두는 것으로 끝입니다.',
      'One scope at the root of the app, and you are done.',
    ),
  ),
  const CodeBlock(L.same('dependencies:\n  flutter_dsl: ^2.0.0')),
  const Callout(
    L(
      '2.0.0은 아직 pub.dev에 게시되지 않았습니다 — 위 제약은 지금은 해석되지 '
          '않습니다. 게시 전까지는 git 의존성이나 path 의존성으로 쓸 수 있습니다.',
      '2.0.0 is not on pub.dev yet, so the constraint above will not '
          'resolve today. Until it ships, depend on it by git or by path.',
    ),
    tone: CalloutTone.warning,
  ),
  const DocText(
    L(
      '앱 루트에 ResponsiveScope를 한 번 감싸면 됩니다. 이게 임계값의 단일 진실 '
          '공급원이고, 동시에 읽기를 저렴하게 만드는 장치입니다 — 스코프가 없어도 '
          '헬퍼는 동작하지만 그때는 raw 너비에 의존해 매 프레임 리빌드됩니다.',
      'Wrap the app once in a ResponsiveScope. It is the single source of '
          'truth for breakpoints, and it is also what makes the reads '
          'cheap: the helpers work without it, but then they depend on the '
          'raw width and rebuild on every frame.',
    ),
  ),
  const CodeBlock(
    L.same(
      'MaterialApp(\n'
      '  builder: (context, child) => ResponsiveScope(child: child!),\n'
      '  home: const DashboardPage(),\n'
      ');',
    ),
  ),
  const Callout(
    L(
      '2.0에서 임계값은 List<double>입니다. const [600, 840, 1200, 1600]은 '
          'List<int>라 컴파일되지 않습니다 — const [600.0, 840.0, 1200.0, 1600.0]으로 '
          '쓰세요. 네 개의 엄격히 증가하는 유한·음수 아닌 값이어야 하고, 디버그 '
          '빌드에서 assert가 검사합니다.',
      'Breakpoints are List<double> in 2.0. A bare const [600, 840, 1200, '
          '1600] is a List<int> and will not compile — write const [600.0, '
          '840.0, 1200.0, 1600.0]. Four strictly ascending, finite, '
          'non-negative values; asserted in debug builds.',
    ),
    tone: CalloutTone.warning,
    title: L('임계값 타입이 바뀌었습니다', 'The threshold type changed'),
  ),
  const DocSubheading(L('베이스 클래스로 분기하기', 'Branching with the base class')),
  const CodeBlock(
    L.same(
      '@ResponsiveView()\n'
      'class DashboardPage extends ResponsiveStatelessWidget {\n'
      '  const DashboardPage({super.key});\n'
      '\n'
      '  @override\n'
      '  Widget buildResponsive(BuildContext context, WindowSize size) =>\n'
      '      Scaffold(\n'
      '        appBar: AppBar(title: Text(size.name)),\n'
      '        body: Responsive.widget(\n'
      '          context,\n'
      '          compact: () => const OnePane(),\n'
      '          expanded: () => const TwoPane(),\n'
      '          large: () => const ThreePane(),\n'
      '        ),\n'
      '      );\n'
      '}',
    ),
  ),
  const DocText(
    L(
      '위젯별 breakpoints 파라미터는 없습니다. 같은 임계값에 두 개의 진실 공급원이 '
          '있으면 레이아웃이 서로 어긋나기 시작합니다.',
      'There is no per-widget breakpoints parameter. Two sources of truth '
          'for the same thresholds is how layouts start disagreeing with '
          'each other.',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

// -------------------------------------------------------------- windowsize

Widget _windowSize(BuildContext context) => [
  const DocHeading(
    L.same('WindowSize'),
    subtitle: L(
      '다섯 클래스, 그리고 그 위의 범위 비교 두 개.',
      'Five classes, and two range predicates over them.',
    ),
  ),
  const DocTable(
    headers: [
      L('클래스', 'Class'),
      L('기본 임계값', 'Default range'),
      L('전형적인 상황', 'Typical situation'),
    ],
    rows: [
      [
        L.same('`compact`'),
        L.same('< 600dp'),
        L('세로 모드 휴대폰, 좁은 창', 'Phone in portrait, narrow window'),
      ],
      [
        L.same('`medium`'),
        L.same('600 – 839dp'),
        L(
          '가로 모드 휴대폰, 작은 태블릿, 반분할 창',
          'Phone in landscape, small tablet, half-screen window',
        ),
      ],
      [
        L.same('`expanded`'),
        L.same('840 – 1199dp'),
        L('태블릿, 펼친 폴더블', 'Tablet, unfolded foldable'),
      ],
      [
        L.same('`large`'),
        L.same('1200 – 1599dp'),
        L('데스크톱 창', 'Desktop window'),
      ],
      [
        L.same('`extraLarge`'),
        L.same('≥ 1600dp'),
        L('큰 데스크톱 창, 외부 모니터', 'Large desktop window, external monitor'),
      ],
    ],
  ),
  const DocText(
    L(
      'dp 범위는 기본값(WindowSizeBreakpoints.material3)입니다. 커스텀 임계값을 '
          '주면 경계는 이동하지만 순서는 그대로이고, atLeast와 atMost의 의미도 '
          '그대로입니다.',
      'Those dp ranges are the defaults (WindowSizeBreakpoints.material3). '
          'Pass your own thresholds and the boundaries move, but the '
          'ordering does not — and neither does what atLeast and atMost '
          'mean.',
    ),
  ),
  _rangeDemo(context),
  const DocSubheading(L('기기 이름이 없는 이유', 'Why there are no device names')),
  const DocText(
    L(
      'isMobile / isTablet / isDesktop은 의도적으로 제공하지 않습니다. 공식 '
          '가이드가 경고하는 바로 그 분기를 이름이 유도하기 때문입니다. 범위가 '
          '필요하면 atLeast와 atMost로 직접 쓰면 되고, 그러면 그 범위가 호출 지점에 '
          '보입니다.',
      'isMobile / isTablet / isDesktop are deliberately absent: the names '
          'invite exactly the branch official guidance warns about. When '
          'you need a range, write it with atLeast and atMost — and then '
          'the range is visible at the call site.',
    ),
  ),
  const CodeBlock(
    L(
      '// 1.x size.isTablet 과 같은 의미\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      '// Exactly what 1.x size.isTablet meant\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _rangeDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'final size = context.windowSize;\n'
    'size.atLeast(WindowSize.expanded)\n'
    'size.atMost(WindowSize.medium)',
  ),
  caption: const L(
    '현재 창에 대해 두 비교가 실제로 평가된 결과입니다.',
    'The predicates, actually evaluated against your window right now.',
  ),
  child: Builder(
    builder: (c) {
      final size = c.windowSize;
      Widget row(String label, bool value) => Row(
        children: [
          Icon(
            value ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: value
                ? Theme.of(c).colorScheme.primary
                : Theme.of(c).colorScheme.outline,
          ),
          const Spacing(w: 8),
          Expanded(child: '$label = $value'.bodyMedium(c)),
        ],
      );
      return [
        'windowSize = ${size.name}'.bodyMedium(c).fontWeight(FontWeight.w700),
        row('atLeast(expanded)', size.atLeast(WindowSize.expanded)),
        row('atMost(medium)', size.atMost(WindowSize.medium)),
        row(
          'atLeast(medium) && atMost(expanded)',
          size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6);
    },
  ),
);

// ------------------------------------------------------------------ facade

Widget _facade(BuildContext context) => [
  const DocHeading(
    L.same('Responsive'),
    subtitle: L(
      '값을 고르는 세 가지 방법. 전부 클래스 이름을 쓰고, 어느 것도 기기를 말하지 않습니다.',
      'Three ways to pick a value. All of them name classes; none names a '
          'device.',
    ),
  ),
  const DocTable(
    headers: [
      L.same('API'),
      L('평가', 'Evaluation'),
      L('미지정 클래스', 'Classes you leave out'),
    ],
    rows: [
      [
        L.same('`Responsive.value<T>`'),
        L('즉시', 'Eager'),
        L(
          '한 단계씩 아래로 캐스케이드. 위젯 노드를 추가하지 않습니다.',
          'Cascade down one class at a time. Adds no widget nodes.',
        ),
      ],
      [
        L.same('`Responsive.widget`'),
        L('지연 (빌더)', 'Lazy (builders)'),
        L(
          '같은 캐스케이드. 선택된 분기만 생성합니다.',
          'The same cascade. Only the selected branch is constructed.',
        ),
      ],
      [
        L.same('`Responsive.bucket<T>`'),
        L('지연 (빌더)', 'Lazy (builders)'),
        L('다섯 개 전부 필수 — 미지정 불가.', 'All five required — none may be left out.'),
      ],
    ],
  ),
  const DocText(
    L(
      'value가 즉시 평가인 이유는 double이나 Color에 thunk를 씌우면 아낄 게 없는데 '
          '클로저만 할당되기 때문입니다. 분기가 위젯일 때만 widget을 쓰세요 — 1.x '
          'Responsive.when은 매 프레임 모든 분기를 만들고 하나만 쓰고 버렸습니다.',
      'value is eager because wrapping a double or a Color in a thunk '
          'allocates a closure to save nothing. Reach for widget when the '
          'branches are widgets: 1.x Responsive.when built every branch on '
          'every frame and threw all but one away.',
    ),
  ),
  _cascadeDemo(context),
  const DocSubheading(
    L(
      'Responsive.widget — 선택된 분기만 생성',
      'Responsive.widget — only one branch is built',
    ),
  ),
  _widgetDemo(context),
  const DocSubheading(
    L(
      'Responsive.bucket — 다섯 개 전부 필수',
      'Responsive.bucket — all five required',
    ),
  ),
  _bucketDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _cascadeDemo(BuildContext context) => LiveDemo(
  code: const L(
    'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded는 medium에서, extraLarge는 large에서 채워집니다',
    'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded fills from medium, extraLarge from large',
  ),
  caption: const L(
    'expanded와 extraLarge를 지정하지 않았는데도 값이 나옵니다 — 캐스케이드입니다.',
    'expanded and extraLarge were never supplied and still resolve. That is '
        'the cascade.',
  ),
  child: Builder(
    builder: (c) {
      final pad = Responsive.value<double>(
        c,
        compact: 8,
        medium: 16,
        large: 32,
      );
      return [
        'padding = $pad'.bodyMedium(c).fontWeight(FontWeight.w700),
        'from ${c.windowSize.name}'
            .bodySmall(c)
            .textColor(Theme.of(c).colorScheme.onSurfaceVariant),
        const Spacing(h: 4),
        Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: Theme.of(c).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: 'padding = $pad'.bodySmall(c),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4);
    },
  ),
);

Widget _widgetDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'Responsive.widget(\n'
    '  context,\n'
    '  compact: () => const Stacked(),\n'
    '  medium: () => const TwoUp(),\n'
    '  expanded: () => const ThreeUp(),\n'
    '  large: () => const FourUp(),\n'
    '  extraLarge: () => const SixUp(),\n'
    ')',
  ),
  caption: const L(
    '다른 네 분기는 생성조차 되지 않습니다 — 빌더를 받기 때문입니다.',
    'The other four branches are never constructed, because it takes builders.',
  ),
  child: Builder(
    builder: (c) => Responsive.widget(
      c,
      compact: () => const SampleBox('compact layout', color: Colors.green),
      medium: () => const SampleBox('medium layout', color: Colors.cyan),
      expanded: () => const SampleBox('expanded layout', color: Colors.blue),
      large: () => const SampleBox('large layout', color: Colors.indigo),
      extraLarge: () =>
          const SampleBox('extraLarge layout', color: Colors.purple),
    ),
  ),
);

Widget _bucketDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'Responsive.bucket<int>(\n'
    '  context,\n'
    '  compact: () => 1,\n'
    '  medium: () => 2,\n'
    '  expanded: () => 3,\n'
    '  large: () => 4,\n'
    '  extraLarge: () => 6,\n'
    ')',
  ),
  caption: const L(
    '컴파일러가 절반만 한 결정을 거부합니다. switch로 쓰는 것도 똑같이 전수적입니다.',
    'The compiler refuses a half-finished decision. A switch on '
        'context.windowSize is equally exhaustive.',
  ),
  child: Builder(
    builder: (c) {
      final columns = Responsive.bucket<int>(
        c,
        compact: () => 1,
        medium: () => 2,
        expanded: () => 3,
        large: () => 4,
        extraLarge: () => 6,
      );
      return [
        'columns = $columns'.bodyMedium(c).fontWeight(FontWeight.w700),
        [
          for (var i = 0; i < columns; i++)
            ColoredBox(color: Theme.of(c).colorScheme.primary).square(26),
        ].row(spacing: 8),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8);
    },
  ),
);

// -------------------------------------------------------------- visibility

Widget _visibility(BuildContext context) => [
  const DocHeading(
    L('가시성과 변환', 'Visibility & transforms'),
    subtitle: L(
      'Widget에 붙는 확장 다섯 개. BuildContext 인자가 필요 없습니다.',
      'Five extensions on Widget, none of which takes a BuildContext.',
    ),
  ),
  const CodeBlock(
    L.same(
      'widget.visibleFrom(WindowSize.expanded)\n'
      'widget.hiddenFrom(WindowSize.large)\n'
      'widget.visibleUpTo(WindowSize.medium)\n'
      'widget.onAtLeast(WindowSize.large, (w) => w.constrained(maxWidth: 1080))\n'
      'widget.onAtMost(WindowSize.compact, (w) => w.paddingAll(8))',
    ),
  ),
  const DocText(
    L(
      '각 확장은 Builder 하나를 삽입합니다 — 그래서 BuildContext를 넘기지 않아도 '
          '됩니다. 그 Builder는 클래스에만 의존하므로 클래스가 바뀔 때만 리빌드되고, '
          '리사이즈의 매 픽셀마다 리빌드되지는 않습니다.',
      'Each one inserts a single Builder, which is what lets you call them '
          'without a BuildContext. That Builder depends on the class only, '
          'so it rebuilds when the class changes and not on every pixel of '
          'a resize.',
    ),
  ),
  _visibilityDemo(context),
  const DocSubheading(L('변환 — 양방향', 'Transforms — both directions')),
  _transformDemo(context),
  const Callout(
    L(
      'hiddenUpTo는 의도적으로 없습니다. visibleFrom과 visibleUpTo가 이미 양방향을 '
          '덮고, hiddenFrom은 visibleUpTo(한 단계 아래)의 설탕입니다. 같은 범위의 네 '
          '번째 표기는 표면만 키우고 도달 범위를 늘리지 않습니다. 반면 onAtMost는 '
          '추가했습니다 — "이 클래스와 그 아래에서만 변환"은 한 번 호출로 표현할 '
          '방법이 아예 없었기 때문입니다.',
      'There is deliberately no hiddenUpTo. visibleFrom and visibleUpTo '
          'already cover both directions, and hiddenFrom is sugar for '
          'visibleUpTo(theClassBelow). A fourth spelling of the same range '
          'would grow the surface without adding reach. onAtMost was the '
          'opposite case, and that is why it was added: "transform at this '
          'class and narrower" had no one-call form at all.',
    ),
    title: L('왜 넷이 아니라 다섯인가', 'Why five and not four'),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _visibilityDemo(BuildContext context) => LiveDemo(
  code: const L(
    "'항상 보임'.bodyMedium(context)\n"
        "'expanded부터'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'large부터 숨김'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'medium까지'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    "'always'.bodyMedium(context)\n"
        "'from expanded'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'hidden from large'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'up to medium'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
  ),
  caption: const L(
    '창을 좁히고 넓히면 항목이 나타나고 사라집니다. 네 줄 중 몇 개가 보이는지 세어 보세요.',
    'Narrow and widen the window and the lines appear and disappear. Count how '
        'many of the four you can see.',
  ),
  child: Builder(
    builder: (c) => [
      const L('항상 보임', 'always')(c).bodyMedium(c),
      const L('expanded부터', 'from expanded')(c)
          .bodyMedium(c)
          .textColor(Colors.blue)
          .visibleFrom(WindowSize.expanded),
      const L('large부터 숨김', 'hidden from large')(c)
          .bodyMedium(c)
          .textColor(Colors.purple)
          .hiddenFrom(WindowSize.large),
      const L('medium까지', 'up to medium')(c)
          .bodyMedium(c)
          .textColor(Colors.green)
          .visibleUpTo(WindowSize.medium),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

Widget _transformDemo(BuildContext context) => LiveDemo(
  code: const L(
    'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // compact보다 좁은 것은 없으므로 = 1.x onMobile',
    'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // nothing is narrower than compact, so this is 1.x onMobile',
  ),
  caption: const L(
    '위는 넓어질 때 여백이 붙고, 아래는 좁아질 때 붙습니다.',
    'The first gains padding as the window grows; the second as it shrinks.',
  ),
  child: Builder(
    builder: (c) => [
      const L(
            'onAtLeast(medium): 넓어지면 여백',
            'onAtLeast(medium): padded when wider',
          )(c)
          .bodySmall(c)
          .box(
            padding: const EdgeInsets.all(6),
            color: Theme.of(c).colorScheme.secondaryContainer,
            radius: 6,
          )
          .onAtLeast(WindowSize.medium, (w) => w.paddingAll(14)),
      const L(
            'onAtMost(compact): 좁아지면 여백',
            'onAtMost(compact): padded when narrower',
          )(c)
          .bodySmall(c)
          .box(
            padding: const EdgeInsets.all(6),
            color: Theme.of(c).colorScheme.tertiaryContainer,
            radius: 6,
          )
          .onAtMost(WindowSize.compact, (w) => w.paddingAll(14)),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

// -------------------------------------------------------------- constraint

Widget _constraint(BuildContext context) => [
  const DocHeading(
    L.same('ConstraintScope'),
    subtitle: L(
      '컴포넌트가 창이 아니라 자기에게 주어진 공간에 반응합니다.',
      'A component responds to the space it was handed, not to the window.',
    ),
  ),
  const DocText(
    L(
      '공식 가이드는 반응형 결정을 둘로 나눕니다. 앱 창이 페이지 골격을 정하고, '
          '컴포넌트에 주어진 공간이 그 컴포넌트의 배치를 정합니다. 1.x에는 앞의 절반만 '
          '있었고, 그래서 300dp 사이드바 안의 카드가 자기가 1800dp 화면에 있다고 '
          '믿었습니다.',
      'Official guidance splits responsive decisions in two: the app '
          'window decides the page skeleton, and the space a component is '
          'given decides how that component lays itself out. 1.x had only '
          'the first half, so a card in a 300dp sidebar believed it was on '
          'an 1800dp screen.',
    ),
  ),
  const CodeBlock(
    L(
      'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // 창이 얼마나 넓든 여기서 windowSize는 compact입니다.\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
      'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // windowSize is compact in here, however wide the window is.\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
    ),
  ),
  _slotDemo(context),
  const DocSubheading(L('무엇이 리빌드되는가', 'What rebuilds')),
  const DocText(
    L(
      '슬롯 안에서 리빌드되는 것은 "슬롯이 얼마나 자주 레이아웃되는지"가 아니라 '
          '"서브트리가 무엇을 읽는지"가 결정합니다. ResponsiveScope와 똑같은 '
          '계약입니다.',
      'What rebuilds inside the slot is decided by what the subtree reads, '
          'not by how often the slot is laid out. It is the same contract '
          'ResponsiveScope offers.',
    ),
  ),
  const DocTable(
    headers: [
      L('슬롯 builder가 읽는 것', 'What the builder reads'),
      L('슬롯 폭 변경 20회', '20 slot resizes'),
      L('설명', 'Why'),
    ],
    rows: [
      [
        L('아무것도', 'nothing'),
        L.same('0'),
        L('의존하는 게 없으므로 한 번만 호출됩니다', 'It depends on nothing, so it runs once'),
      ],
      [
        L.same('`context.windowSize`'),
        L('0 (교차 시 1)', '0 (1 per crossing)'),
        L('클래스가 바뀔 때만', 'Only when the class changes'),
      ],
      [
        L.same('`context.windowWidth`'),
        L.same('20'),
        L('요청한 대로 매 변경마다', 'Every change, as asked'),
      ],
    ],
  ),
  const Callout(
    L(
      '이 계약은 처음에 성립하지 않았습니다. ConstraintScope가 자식 위젯을 '
          'LayoutBuilder 콜백 안에서 만들었기 때문에, 제약이 바뀔 때마다 '
          'Element.updateChild에 새 인스턴스를 넘겨 서브트리를 강제 리빌드했습니다 — '
          '의존성 시스템을 통째로 우회한 것입니다. 측정: 클래스 안에서 슬롯을 20회 '
          '리사이즈할 때 20회 리빌드, 그리고 builder가 클래스를 읽든 너비를 읽든 '
          '아무것도 읽지 않든 전부 동일. 2.0의 핵심 주장이 2.0이 추가한 기능에는 '
          '적용되지 않고 있었습니다. 자식 생성을 콜백 밖으로 올려 고쳤고, 회귀 테스트 '
          '4개로 고정했습니다.',
      'This contract did not hold at first. ConstraintScope built its child '
          'inside the LayoutBuilder callback, so every constraint change '
          'handed Element.updateChild a new instance and force-rebuilt the '
          'subtree — bypassing the dependency system entirely. Measured: 20 '
          'rebuilds across 20 within-class slot resizes, and identical '
          'whether the builder read the class, the width, or nothing at '
          'all. The central claim of 2.0 did not apply to the feature 2.0 '
          'added. Fixed by constructing the child one level up, and pinned '
          'by four regression tests.',
    ),
    tone: CalloutTone.measured,
    title: L('감사에서 찾은 결함', 'A defect the audit found'),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _slotDemo(BuildContext context) => LiveDemo(
  code: const L(
    '// 같은 위젯, 다른 슬롯\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    '// Same widget, different slots\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
  ),
  caption: const L(
    '창이 extraLarge여도 왼쪽은 compact, 오른쪽은 medium입니다. 폭을 고정했으므로 창 '
        '크기와 무관하게 항상 다릅니다.',
    'Even on an extraLarge window the left slot is compact and the right one '
        'medium. Both widths are fixed, so they disagree at any window size.',
  ),
  child: SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 280, child: ConstraintScope(builder: _slotCard)),
        const Spacing(w: 12),
        SizedBox(width: 620, child: ConstraintScope(builder: _slotCard)),
      ],
    ),
  ),
);

Widget _slotCard(BuildContext context) =>
    [
          'slot class: ${context.windowSize.name}'
              .labelLarge(context)
              .fontWeight(FontWeight.w700),
          'slot width: ${context.windowWidth.toInt()}dp'
              .bodySmall(context)
              .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
          const Spacing(h: 4),
          Responsive.widget(
            context,
            compact: () => [
              const L('stacked', 'stacked')(context).bodySmall(context),
              const L('좁은 슬롯이라', 'because the slot is narrow')(context)
                  .bodySmall(context),
            ].column(crossAxisAlignment: CrossAxisAlignment.start),
            medium: () => [
              const L('side by side', 'side by side')(context)
                  .bodySmall(context),
              const Spacing(w: 8),
              const L('넓은 슬롯', 'wider slot')(context).bodySmall(context),
            ].row(),
          ),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2)
        .box(
          padding: const EdgeInsets.all(12),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          radius: 10,
        );

// -------------------------------------------------------------------- perf

Widget _perf(BuildContext context) => [
  const DocHeading(
    L('성능', 'Performance'),
    subtitle: L(
      '주장이 아니라 측정값입니다. 전부 저장소의 테스트로 고정돼 있습니다.',
      'Measurements, not claims. Every figure here is pinned by a test in '
          'the repository.',
    ),
  ),
  const DocSubheading(
    L(
      '리빌드 횟수 — 실제 1.1.0 코드와 같은 하네스로 측정',
      'Rebuild counts — measured against real 1.1.0 with the same harness',
    ),
  ),
  const DocTable(
    headers: [
      L('20프레임 측정', 'Over 20 frames'),
      L.same('1.1.0'),
      L.same('2.0.0'),
    ],
    rows: [
      [
        L('같은 클래스 내 리사이즈', 'Resize inside one class'),
        L.same('20'),
        L.same('0'),
      ],
      [L.same('`Responsive.value`'), L.same('20'), L.same('0')],
      [L('임계값 통과', 'Crossing a threshold'), L.same('—'), L.same('1')],
      [
        L('소프트 키보드 / 높이 변경', 'Soft keyboard / height change'),
        L.same('0'),
        L.same('0'),
      ],
      [
        L('스코프 없이 클래스 읽기', 'Reading the class with no scope'),
        L.same('—'),
        L.same('20'),
      ],
    ],
  ),
  const DocText(
    L(
      '키보드와 높이는 1.1.0에서 이미 0이었습니다 — 고친 게 아니라 고정한 것입니다. '
          '마지막 행이 중요합니다: 0을 사주는 것은 enum이 아니라 ResponsiveScope입니다.',
      'The keyboard and height rows were already 0 in 1.1.0 — they are '
          'pinned, not fixed. The last row is the important one: what buys '
          'the zero is the ResponsiveScope, not the enum.',
    ),
  ),
  _rebuildRaceDemo(context),
  const DocSubheading(
    L(
      '프레임 시간 — 실제 앱, A/B 교대 5쌍 중앙값',
      'Frame cost — a real app, median of five alternating A/B pairs',
    ),
  ),
  const DocTable(
    headers: [
      L('프레임당', 'Per frame'),
      L.same('2.0'),
      L('모든 소비자 리빌드', 'Every consumer rebuilding'),
      L('비율', 'Ratio'),
    ],
    rows: [
      [
        L('클래스 내', 'Inside one class'),
        L.same('3,447 µs'),
        L.same('4,835 µs'),
        L.same('1.47× (1.20–1.79)'),
      ],
      [
        L('임계값 통과', 'Crossing'),
        L.same('5,074 µs'),
        L.same('4,620 µs'),
        L('차이 측정 불가', 'no measurable difference'),
      ],
      [
        L('전체 드래그 500→1700dp', 'A full drag, 500→1700dp'),
        L.same('2,548 µs'),
        L.same('3,204 µs'),
        L.same('1.27× (1.15–1.46)'),
      ],
    ],
  ),
  const Callout(
    L(
      '실제 앱에서 체감 이득은 합성 벤치마크의 3.6배가 아니라 약 1.3배입니다. 창 '
          '리사이즈는 아무 위젯도 리빌드되지 않아도 보이는 트리의 레이아웃 패스를 '
          '강제하고, 실제 앱에서는 레이아웃이 프레임 비용의 대부분입니다. 리빌드 '
          '횟수는 정확히 0이지만, 그게 차지하는 프레임 시간 몫은 소수입니다.',
      'In a real app the win is about 1.3×, not the 3.6× the isolated '
          'benchmark reports. A window resize forces a layout pass over the '
          'visible tree whether or not anything rebuilds, and in a real app '
          'layout is most of the frame. The rebuild count is exactly zero; '
          'the share of frame time it accounts for is a minority.',
    ),
    tone: CalloutTone.measured,
    title: L('정직한 수치', 'The honest number'),
  ),
  const DocSubheading(L('노드 비용', 'Node cost')),
  const DocTable(
    headers: [L('래퍼', 'Wrapper'), L('추가 노드', 'Nodes added')],
    rows: [
      [
        L.same(
          '`paddingAll` `center` `align` `rounded` `backgroundColor` '
          '`width` `height` `size` `square` `constrained` `aspectRatio`',
        ),
        L.same('1'),
      ],
      [
        L(
          '`onTap` — GestureDetector가 3개를 더 펼칩니다',
          '`onTap` — GestureDetector inflates to three more',
        ),
        L.same('4'),
      ],
      [L.same('`.box(...)`, `Spacing`'), L.same('2')],
      [
        L(
          '텍스트 스타일링 7개, 조건부 확장, `Iterable.row`/`.column`, `Responsive.value`',
          'All 7 text styling members, the conditionals, '
              '`Iterable.row`/`.column`, `Responsive.value`',
        ),
        L.same('0'),
      ],
    ],
  ),
  const DocText(
    L(
      '분류기 WindowSizeBreakpoints.resolve 자체는 호출당 3.6 ns라 병목이 되는 일이 '
          '없습니다. 그리고 .box는 트리를 얕게 하지 않습니다 — 클립을 맞춰 비교하면 '
          '체인이 3노드, .box가 4노드입니다. Container가 그 자체로 '
          'DecoratedBox·Padding·클립을 만드는 위젯이기 때문입니다.',
      'The classifier itself costs 3.6 ns per call, so it is never the '
          'bottleneck. And .box does not give you a shallower tree: '
          'comparing only forms that clip alike, the chain is 3 nodes and '
          '.box is 4, because Container is itself a widget that builds a '
          'DecoratedBox, a Padding and a clip.',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _rebuildRaceDemo(BuildContext context) => LiveDemo(
  code: const L(
    'context.windowSize   // 클래스 의존 -> 드물게 리빌드\n'
        'context.windowWidth  // 너비 의존   -> 매 프레임',
    'context.windowSize   // class dependency -> rare rebuilds\n'
        'context.windowWidth  // width dependency -> every frame',
  ),
  caption: const L(
    '창 가장자리를 드래그해 보세요. 오른쪽 숫자는 계속 올라가고 왼쪽은 임계값을 넘을 '
        '때만 움직입니다. 두 카운터는 const라 바깥이 리빌드돼도 강제로 다시 그려지지 '
        '않습니다 — 그게 없으면 둘이 똑같이 올라가 데모가 거짓말을 합니다.',
    'Drag the window edge. The right number climbs continuously; the left one '
        'moves only when you cross a breakpoint. Both counters are const, so a '
        'rebuild of the page around them does not force them to rebuild — '
        'without that they would tick together and the demo would lie.',
  ),
  child: const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _ClassCounter()),
      Spacing(w: 12),
      Expanded(child: _WidthCounter()),
    ],
  ),
);

Widget _counterTile(
  BuildContext context, {
  required String label,
  required String value,
  required int builds,
  required Color color,
}) =>
    [
          label.labelSmall(context).textColor(color),
          value.titleMedium(context).fontWeight(FontWeight.w700),
          '$builds builds'
              .bodySmall(context)
              .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2)
        .box(
          padding: const EdgeInsets.all(12),
          color: color.withValues(alpha: 0.08),
          radius: 10,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        );

class _ClassCounter extends StatelessWidget {
  const _ClassCounter();

  /// Static so it survives this widget's own disposal.
  static int builds = 0;

  @override
  Widget build(BuildContext context) {
    final size = context.windowSize;
    builds++;
    return _counterTile(
      context,
      label: 'context.windowSize',
      value: size.name,
      builds: builds,
      color: Colors.green,
    );
  }
}

class _WidthCounter extends StatelessWidget {
  const _WidthCounter();

  static int builds = 0;

  @override
  Widget build(BuildContext context) {
    final width = context.windowWidth;
    builds++;
    return _counterTile(
      context,
      label: 'context.windowWidth',
      value: '${width.toInt()}dp',
      builds: builds,
      color: Colors.deepOrange,
    );
  }
}

// ----------------------------------------------------------------- migrate

Widget _migrate(BuildContext context) => [
  const DocHeading(
    L('1.x에서 2.0으로', '1.x to 2.0'),
    subtitle: L(
      '함정이 하나 있고, 직관적인 쪽이 틀린 쪽입니다.',
      'There is one trap, and the intuitive answer is the wrong one.',
    ),
  ),
  const Callout(
    L(
      '1.x는 세 버킷을 다섯 클래스에 걸쳐 썼습니다. mobile은 compact, tablet은 '
          'medium과 expanded, desktop은 large와 extraLarge였습니다. 따라서 3인자 '
          '호출은 compact: / medium: / large: 로 번역되고, 2.0의 캐스케이드가 '
          'expanded를 medium에서, extraLarge를 large에서 채워 1.x와 정확히 '
          '일치시킵니다. 1.x가 desktop:이라고 한 자리에 expanded:를 쓰면 '
          '840–1199dp에서 동작이 조용히 달라집니다.',
      '1.x had three buckets spread over five classes: mobile was compact, '
          'tablet was medium AND expanded, desktop was large AND '
          'extraLarge. So a three-argument call translates to compact: / '
          'medium: / large:, and 2.0\'s cascade refills expanded from '
          'medium and extraLarge from large to match 1.x exactly. Reaching '
          'for expanded: where 1.x said desktop: silently changes behaviour '
          'at 840–1199dp.',
    ),
    tone: CalloutTone.warning,
    title: L('한 클래스 어긋남', 'Off by one class'),
  ),
  const DocTable(
    headers: [L.same('1.x'), L.same('2.0')],
    rows: [
      [L.same('`ScreenSize`'), L.same('`WindowSize`')],
      [L.same('`ResponsiveScope.of(context)`'), L.same('`context.windowSize`')],
      [
        L.same('`ResponsiveScope.dataOf(context)`'),
        L(
          '`context.windowSize`와 `context.windowWidth`를 따로. 셋을 한꺼번에 '
              '의존하는 것이 2.0이 없앤 과다 구독입니다.',
          '`context.windowSize` and `context.windowWidth`, separately. '
              'Depending on all three at once is the over-subscription 2.0 '
              'removes.',
        ),
      ],
      [
        L.same('`ResponsiveScope.maybeOf`'),
        L(
          '후속 없음 — `context.windowSize`는 null을 반환하지 않습니다',
          'No successor — `context.windowSize` never returns null',
        ),
      ],
      [
        L.same('`breakpoints: const [600, 840, …]`'),
        L.same('`const [600.0, 840.0, …]` — List<double>'),
      ],
      [L.same('`size.isMobile`'), L.same('`size == WindowSize.compact`')],
      [
        L.same('`size.isTablet`'),
        L.same(
          '`size.atLeast(WindowSize.medium) && '
          'size.atMost(WindowSize.expanded)`',
        ),
      ],
      [L.same('`size.isDesktop`'), L.same('`size.atLeast(WindowSize.large)`')],
      [
        L.same('`Responsive.value(context, mobile: a, tablet: b, desktop: c)`'),
        L.same('`Responsive.value(context, compact: a, medium: b, large: c)`'),
      ],
      [
        L.same('`Responsive.when(context, mobile: A(), desktop: B())`'),
        L.same(
          '`Responsive.widget(context, compact: () => A(), '
          'large: () => B())`',
        ),
      ],
      [
        L.same('`ResponsiveBuilder(mobile: …, desktop: …)`'),
        L.same('`Responsive.widget(context, compact: …, large: …)`'),
      ],
      [
        L.same('`widget.hideOnMobile()`'),
        L.same('`widget.visibleFrom(WindowSize.medium)`'),
      ],
      [
        L.same('`widget.hideOnDesktop()`'),
        L.same('`widget.visibleUpTo(WindowSize.expanded)`'),
      ],
      [
        L.same('`widget.onMobile(f)`'),
        L.same('`widget.onAtMost(WindowSize.compact, f)`'),
      ],
      [
        L.same('`widget.onDesktop(f)`'),
        L.same('`widget.onAtLeast(WindowSize.large, f)`'),
      ],
      [
        L.same('`widget.onTablet(f)`'),
        L(
          '밴드이므로 한 번 호출로는 불가: `size.atLeast(medium) && '
              'size.atMost(expanded)`로 분기',
          'A band, so no one-call form: branch on `size.atLeast(medium) && '
              'size.atMost(expanded)`',
        ),
      ],
      [
        L.same('`widget.hideOnTablet()`'),
        L(
          '그 밴드의 부정이라 서로 떨어진 두 구간입니다: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          'The negation of that band, so two disjoint ranges: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
        ),
      ],
      [
        L.same('`@ResponsiveView(breakpoints: […])` / `@BreakpointOverride`'),
        L('삭제 — 스코프 한 곳에서 설정', 'Removed — configure once on the scope'),
      ],
    ],
  ),
  const DocSubheading(L('대체 없이 삭제된 것', 'Removed with no replacement')),
  const DocText(
    L(
      '0.1.x API(marginAll, String.text, gap 계열, ifTrue/ifFalse)와 프레임워크 '
          '내장 package:flutter/material.dart 테마 지원입니다. 후자는 2.0에서 조용히 '
          '폴백 타이포그래피로 떨어집니다 — 예외도 컴파일 에러도 없이 텍스트가 자기 '
          '테마를 잃습니다. 올리기 전에 flutter pub add material_ui 후 dart fix '
          '--apply --code=migrate_design_widgets 를 실행하세요.',
      'The 0.1.x APIs (marginAll, String.text, the gap family, '
          'ifTrue/ifFalse) and theme support for the in-framework '
          'package:flutter/material.dart. That last one degrades silently '
          'in 2.0: no exception, no compile error, the text just loses your '
          'theme and falls back to default typography. Before upgrading, '
          'run flutter pub add material_ui and then dart fix --apply '
          '--code=migrate_design_widgets.',
    ),
  ),
  const Callout(
    L(
      '위 표는 test/responsive/migration_equivalence_test.dart가 1.1.0의 폴백 '
          '체인과 플래그 정의를 소스에서 전사해 모든 행을 다섯 클래스에서 '
          '대조합니다. 등가성 주장은 빌드를 깨뜨리지 않고 레이아웃만 조용히 바꾸는 '
          '유일한 종류의 문서 오류라서, 산문으로 두지 않았습니다.',
      'The table above is pinned by '
          'test/responsive/migration_equivalence_test.dart, which '
          'transcribes 1.1.0\'s fallback chain and flag definitions from '
          'its source and checks every row at all five classes. An '
          'equivalence claim is the one kind of documentation error that '
          'changes a layout without breaking a build, so it is not left as '
          'prose.',
    ),
    tone: CalloutTone.measured,
    title: L('이 표는 테스트로 고정돼 있습니다', 'This table is pinned by a test'),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);
