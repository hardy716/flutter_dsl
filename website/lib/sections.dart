// The documentation content. Every demo here is live: resize the browser
// window and the page reacts, because it is running the package it documents.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';
import 'sections_api.dart';

/// One entry in the sidebar.
class DocSection {
  const DocSection({
    required this.id,
    required this.label,
    required this.icon,
    required this.build,
  });

  final String id;
  final String label;
  final IconData icon;
  final Widget Function(BuildContext context) build;
}

final docSections = <DocSection>[
  DocSection(
    id: 'overview',
    label: '개요',
    icon: Icons.flag_outlined,
    build: _overview,
  ),
  DocSection(
    id: 'start',
    label: '시작하기',
    icon: Icons.play_arrow_outlined,
    build: _start,
  ),
  DocSection(
    id: 'windowsize',
    label: 'WindowSize',
    icon: Icons.aspect_ratio_outlined,
    build: _windowSize,
  ),
  DocSection(
    id: 'facade',
    label: 'Responsive',
    icon: Icons.call_split_outlined,
    build: _facade,
  ),
  DocSection(
    id: 'visibility',
    label: '가시성 · 변환',
    icon: Icons.visibility_outlined,
    build: _visibility,
  ),
  DocSection(
    id: 'constraint',
    label: 'ConstraintScope',
    icon: Icons.crop_free_outlined,
    build: _constraint,
  ),
  DocSection(id: 'perf', label: '성능', icon: Icons.speed_outlined, build: _perf),
  DocSection(
    id: 'text',
    label: '텍스트',
    icon: Icons.text_fields_outlined,
    build: textSection,
  ),
  DocSection(
    id: 'layout',
    label: '레이아웃 · 여백',
    icon: Icons.space_dashboard_outlined,
    build: layoutSection,
  ),
  DocSection(
    id: 'sizing',
    label: '크기',
    icon: Icons.straighten_outlined,
    build: sizingSection,
  ),
  DocSection(
    id: 'decoration',
    label: '장식 · .box',
    icon: Icons.palette_outlined,
    build: decorationSection,
  ),
  DocSection(
    id: 'collection',
    label: '컬렉션 · 간격',
    icon: Icons.view_agenda_outlined,
    build: collectionSection,
  ),
  DocSection(
    id: 'conditional',
    label: '조건부',
    icon: Icons.alt_route_outlined,
    build: conditionalSection,
  ),
  DocSection(
    id: 'tokens',
    label: '토큰 · 카탈로그',
    icon: Icons.category_outlined,
    build: tokensSection,
  ),
  DocSection(
    id: 'migrate',
    label: '마이그레이션',
    icon: Icons.swap_horiz_outlined,
    build: _migrate,
  ),
];

// ---------------------------------------------------------------- overview

Widget _overview(BuildContext context) => [
  const DocHeading('개요', subtitle: '기기 이름을 버리고 Material 3 창 크기 클래스로 갔습니다.'),
  const DocText(
    '1.x는 mobile / tablet / desktop 세 가지로 분기했습니다. Flutter 공식 가이드는 '
    '"device type and app window size aren\'t really strongly connected"이라고 '
    '명시하고 기기 종류를 검사하는 코드를 쓰지 말라고 경고합니다. 더 결정적인 건 세 개의 '
    '이름으로는 medium과 expanded의 차이를 표현할 방법이 아예 없었다는 점입니다 — 그런데 '
    '그 구분이 Material 3 윈도우잉이 추가하는 핵심입니다.',
  ),
  const Callout(
    '1.x 코드에서 WindowSize.expanded와 extraLarge는 분류기가 만들어내는 곳에만 등장하고 '
    '소비하는 곳이 한 군데도 없었습니다. 패키지가 스스로 차별점이라고 내세운 것을 자기 '
    'DSL로는 쓸 수 없는 상태였습니다. 그게 2.0이 존재하는 이유입니다.',
    tone: CalloutTone.measured,
    title: '측정으로 확인한 출발점',
  ),
  const DocSubheading('이 페이지에 대하여'),
  const DocText(
    '이 문서는 Flutter로 만들어 웹으로 빌드했고, flutter_dsl을 의존성으로 씁니다. '
    '좌측 내비게이션이 접히는 방식, 아래 모든 데모가 반응하는 방식, 코드와 결과가 나란히 '
    '놓이는지 위아래로 쌓이는지까지 전부 이 패키지가 결정합니다. 창 너비를 직접 바꿔 '
    '보세요 — 설명이 아니라 실행 결과입니다.',
  ),
  _windowClassReadout(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

/// A permanent live readout, used in two sections.
Widget _windowClassReadout(BuildContext context) => LiveDemo(
  code:
      "final size = context.windowSize;   // 클래스에 의존\n"
      "final width = context.windowWidth; // 너비에 의존\n"
      "final bp = ResponsiveModel.breakpointsOf(context);",
  caption: '창을 좁히거나 넓히면 세 값이 각각 다른 빈도로 바뀝니다.',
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
  const DocHeading('시작하기', subtitle: '스코프 하나를 앱 루트에 두는 것으로 끝입니다.'),
  const CodeBlock('dependencies:\n  flutter_dsl: ^2.0.0'),
  const Callout(
    '2.0.0은 아직 pub.dev에 게시되지 않았습니다 — 위 제약은 지금은 해석되지 않습니다. '
    '게시 전까지는 git 의존성이나 path 의존성으로 쓸 수 있습니다.',
    tone: CalloutTone.warning,
  ),
  const DocText(
    '앱 루트에 ResponsiveScope를 한 번 감싸면 됩니다. 이게 임계값의 단일 진실 공급원이고, '
    '동시에 읽기를 저렴하게 만드는 장치입니다 — 스코프가 없어도 헬퍼는 동작하지만 그때는 '
    'raw 너비에 의존해 매 프레임 리빌드됩니다.',
  ),
  const CodeBlock(
    'MaterialApp(\n'
    '  builder: (context, child) => ResponsiveScope(child: child!),\n'
    '  home: const DashboardPage(),\n'
    ');',
  ),
  const Callout(
    '2.0에서 임계값은 List<double>입니다. const [600, 840, 1200, 1600]은 List<int>라 '
    '컴파일되지 않습니다 — const [600.0, 840.0, 1200.0, 1600.0]으로 쓰세요. 네 개의 '
    '엄격히 증가하는 유한·음수 아닌 값이어야 하고, 디버그 빌드에서 assert가 검사합니다.',
    tone: CalloutTone.warning,
    title: '임계값 타입이 바뀌었습니다',
  ),
  const DocSubheading('베이스 클래스로 분기하기'),
  const CodeBlock(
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
  const DocText(
    '위젯별 breakpoints 파라미터는 없습니다. 같은 임계값에 두 개의 진실 공급원이 있으면 '
    '레이아웃이 서로 어긋나기 시작합니다.',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

// -------------------------------------------------------------- windowsize

Widget _windowSize(BuildContext context) => [
  const DocHeading('WindowSize', subtitle: '다섯 클래스, 그리고 그 위의 범위 비교 두 개.'),
  const DocTable(
    headers: ['클래스', '기본 임계값', '전형적인 상황'],
    rows: [
      ['`compact`', '< 600dp', '세로 모드 휴대폰, 좁은 창'],
      ['`medium`', '600 – 839dp', '가로 모드 휴대폰, 작은 태블릿, 반분할 창'],
      ['`expanded`', '840 – 1199dp', '태블릿, 펼친 폴더블'],
      ['`large`', '1200 – 1599dp', '데스크톱 창'],
      ['`extraLarge`', '≥ 1600dp', '큰 데스크톱 창, 외부 모니터'],
    ],
  ),
  const DocText(
    'dp 범위는 기본값(WindowSizeBreakpoints.material3)입니다. 커스텀 임계값을 주면 '
    '경계는 이동하지만 순서는 그대로이고, atLeast와 atMost의 의미도 그대로입니다.',
  ),
  _rangeDemo(context),
  const DocSubheading('기기 이름이 없는 이유'),
  const DocText(
    'isMobile / isTablet / isDesktop은 의도적으로 제공하지 않습니다. 공식 가이드가 '
    '경고하는 바로 그 분기를 이름이 유도하기 때문입니다. 범위가 필요하면 atLeast와 '
    'atMost로 직접 쓰면 되고, 그러면 그 범위가 호출 지점에 보입니다.',
  ),
  const CodeBlock(
    "// 1.x size.isTablet 과 같은 의미\n"
    "size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)",
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _rangeDemo(BuildContext context) => LiveDemo(
  code:
      "final size = context.windowSize;\n"
      "size.atLeast(WindowSize.expanded)\n"
      "size.atMost(WindowSize.medium)",
  caption: '현재 창에 대해 두 비교가 실제로 평가된 결과입니다.',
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
    'Responsive',
    subtitle: '값을 고르는 세 가지 방법. 전부 클래스 이름을 쓰고, 어느 것도 기기를 말하지 않습니다.',
  ),
  const DocTable(
    headers: ['API', '평가', '미지정 클래스'],
    rows: [
      ['`Responsive.value<T>`', '즉시', '한 단계씩 아래로 캐스케이드. 위젯 노드를 추가하지 않습니다.'],
      ['`Responsive.widget`', '지연 (빌더)', '같은 캐스케이드. 선택된 분기만 생성합니다.'],
      ['`Responsive.bucket<T>`', '지연 (빌더)', '다섯 개 전부 필수 — 미지정 불가.'],
    ],
  ),
  const DocText(
    'value가 즉시 평가인 이유는 double이나 Color에 thunk를 씌우면 아낄 게 없는데 클로저만 '
    '할당되기 때문입니다. 분기가 위젯일 때만 widget을 쓰세요 — 1.x Responsive.when은 매 '
    '프레임 모든 분기를 만들고 하나만 쓰고 버렸습니다.',
  ),
  _cascadeDemo(context),
  const DocSubheading('Responsive.widget — 선택된 분기만 생성'),
  _widgetDemo(context),
  const DocSubheading('Responsive.bucket — 다섯 개 전부 필수'),
  _bucketDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _cascadeDemo(BuildContext context) => LiveDemo(
  code:
      "Responsive.value<double>(\n"
      "  context,\n"
      "  compact: 8,\n"
      "  medium: 16,\n"
      "  large: 32,\n"
      ")  // expanded는 medium에서, extraLarge는 large에서 채워집니다",
  caption: 'expanded와 extraLarge를 지정하지 않았는데도 값이 나옵니다 — 캐스케이드입니다.',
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
  code:
      "Responsive.widget(\n"
      "  context,\n"
      "  compact: () => const Stacked(),\n"
      "  medium: () => const TwoUp(),\n"
      "  expanded: () => const ThreeUp(),\n"
      "  large: () => const FourUp(),\n"
      "  extraLarge: () => const SixUp(),\n"
      ")",
  caption: '다른 네 분기는 생성조차 되지 않습니다 — 빌더를 받기 때문입니다.',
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
  code:
      "Responsive.bucket<int>(\n"
      "  context,\n"
      "  compact: () => 1,\n"
      "  medium: () => 2,\n"
      "  expanded: () => 3,\n"
      "  large: () => 4,\n"
      "  extraLarge: () => 6,\n"
      ")",
  caption: '컴파일러가 절반만 한 결정을 거부합니다. switch로 쓰는 것도 똑같이 전수적입니다.',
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
    '가시성 · 변환',
    subtitle: 'Widget에 붙는 확장 다섯 개. BuildContext 인자가 필요 없습니다.',
  ),
  const CodeBlock(
    "widget.visibleFrom(WindowSize.expanded)\n"
    "widget.hiddenFrom(WindowSize.large)\n"
    "widget.visibleUpTo(WindowSize.medium)\n"
    "widget.onAtLeast(WindowSize.large, (w) => w.constrained(maxWidth: 1080))\n"
    "widget.onAtMost(WindowSize.compact, (w) => w.paddingAll(8))",
  ),
  const DocText(
    '각 확장은 Builder 하나를 삽입합니다 — 그래서 BuildContext를 넘기지 않아도 됩니다. '
    '그 Builder는 클래스에만 의존하므로 클래스가 바뀔 때만 리빌드되고, 리사이즈의 매 '
    '픽셀마다 리빌드되지는 않습니다.',
  ),
  _visibilityDemo(context),
  const DocSubheading('변환 — 양방향'),
  _transformDemo(context),
  const Callout(
    'hiddenUpTo는 의도적으로 없습니다. visibleFrom과 visibleUpTo가 이미 양방향을 덮고, '
    'hiddenFrom은 visibleUpTo(한 단계 아래)의 설탕입니다. 같은 범위의 네 번째 표기는 '
    '표면만 키우고 도달 범위를 늘리지 않습니다. 반면 onAtMost는 추가했습니다 — "이 '
    '클래스와 그 아래에서만 변환"은 한 번 호출로 표현할 방법이 아예 없었기 때문입니다.',
    title: '왜 넷이 아니라 다섯인가',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _visibilityDemo(BuildContext context) => LiveDemo(
  code:
      "'항상 보임'.bodyMedium(context)\n"
      "'expanded부터'.bodyMedium(context)\n"
      "    .visibleFrom(WindowSize.expanded)\n"
      "'large부터 숨김'.bodyMedium(context)\n"
      "    .hiddenFrom(WindowSize.large)\n"
      "'medium까지'.bodyMedium(context)\n"
      "    .visibleUpTo(WindowSize.medium)",
  caption: '창을 좁히고 넓히면 항목이 나타나고 사라집니다. 네 줄 중 몇 개가 보이는지 세어 보세요.',
  child: Builder(
    builder: (c) => [
      '항상 보임'.bodyMedium(c),
      'expanded부터'
          .bodyMedium(c)
          .textColor(Colors.blue)
          .visibleFrom(WindowSize.expanded),
      'large부터 숨김'
          .bodyMedium(c)
          .textColor(Colors.purple)
          .hiddenFrom(WindowSize.large),
      'medium까지'
          .bodyMedium(c)
          .textColor(Colors.green)
          .visibleUpTo(WindowSize.medium),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

Widget _transformDemo(BuildContext context) => LiveDemo(
  code:
      "widget\n"
      "  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n"
      "\n"
      "widget\n"
      "  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n"
      "  // compact보다 좁은 것은 없으므로\n"
      "  // = 1.x onMobile",
  caption: '위는 넓어질 때 여백이 붙고, 아래는 좁아질 때 붙습니다.',
  child: Builder(
    builder: (c) => [
      'onAtLeast(medium): 넓어지면 여백'
          .bodySmall(c)
          .box(
            padding: const EdgeInsets.all(6),
            color: Theme.of(c).colorScheme.secondaryContainer,
            radius: 6,
          )
          .onAtLeast(WindowSize.medium, (w) => w.paddingAll(14)),
      'onAtMost(compact): 좁아지면 여백'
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
    'ConstraintScope',
    subtitle: '컴포넌트가 창이 아니라 자기에게 주어진 공간에 반응합니다.',
  ),
  const DocText(
    '공식 가이드는 반응형 결정을 둘로 나눕니다. 앱 창이 페이지 골격을 정하고, 컴포넌트에 '
    '주어진 공간이 그 컴포넌트의 배치를 정합니다. 1.x에는 앞의 절반만 있었고, 그래서 '
    '300dp 사이드바 안의 카드가 자기가 1800dp 화면에 있다고 믿었습니다.',
  ),
  const CodeBlock(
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
  ),
  _slotDemo(context),
  const DocSubheading('무엇이 리빌드되는가'),
  const DocText(
    '슬롯 안에서 리빌드되는 것은 "슬롯이 얼마나 자주 레이아웃되는지"가 아니라 "서브트리가 '
    '무엇을 읽는지"가 결정합니다. ResponsiveScope와 똑같은 계약입니다.',
  ),
  const DocTable(
    headers: ['슬롯 builder가 읽는 것', '슬롯 폭 변경 20회', '설명'],
    rows: [
      ['아무것도', '0', '의존하는 게 없으므로 한 번만 호출됩니다'],
      ['`context.windowSize`', '0 (교차 시 1)', '클래스가 바뀔 때만'],
      ['`context.windowWidth`', '20', '요청한 대로 매 변경마다'],
    ],
  ),
  const Callout(
    '이 계약은 처음에 성립하지 않았습니다. ConstraintScope가 자식 위젯을 LayoutBuilder '
    '콜백 안에서 만들었기 때문에, 제약이 바뀔 때마다 Element.updateChild에 새 인스턴스를 '
    '넘겨 서브트리를 강제 리빌드했습니다 — 의존성 시스템을 통째로 우회한 것입니다. 측정: '
    '클래스 안에서 슬롯을 20회 리사이즈할 때 20회 리빌드, 그리고 builder가 클래스를 읽든 '
    '너비를 읽든 아무것도 읽지 않든 전부 동일. 2.0의 핵심 주장이 2.0이 추가한 기능에는 '
    '적용되지 않고 있었습니다. 자식 생성을 콜백 밖으로 올려 고쳤고, 회귀 테스트 4개로 '
    '고정했습니다.',
    tone: CalloutTone.measured,
    title: '감사에서 찾은 결함',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _slotDemo(BuildContext context) => LiveDemo(
  code:
      "// 같은 위젯, 다른 슬롯\n"
      "SizedBox(width: 280, child: ConstraintScope(builder: card))\n"
      "SizedBox(width: 620, child: ConstraintScope(builder: card))",
  caption:
      '창이 extraLarge여도 왼쪽은 compact, 오른쪽은 medium입니다. 폭을 고정했으므로 창 '
      '크기와 무관하게 항상 다릅니다.',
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
              'stacked'.bodySmall(context),
              '좁은 슬롯이라'.bodySmall(context),
            ].column(crossAxisAlignment: CrossAxisAlignment.start),
            medium: () => [
              'side by side'.bodySmall(context),
              const Spacing(w: 8),
              '넓은 슬롯'.bodySmall(context),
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
  const DocHeading('성능', subtitle: '주장이 아니라 측정값입니다. 전부 저장소의 테스트로 고정돼 있습니다.'),
  const DocSubheading('리빌드 횟수 — 실제 1.1.0 코드와 같은 하네스로 측정'),
  const DocTable(
    headers: ['20프레임 측정', '1.1.0', '2.0.0'],
    rows: [
      ['같은 클래스 내 리사이즈', '20', '0'],
      ['`Responsive.value`, 같은 클래스 내', '20', '0'],
      ['임계값 통과', '—', '1'],
      ['소프트 키보드 / 높이 변경', '0', '0'],
      ['스코프 없이 클래스 읽기', '—', '20'],
    ],
  ),
  const DocText(
    '키보드와 높이는 1.1.0에서 이미 0이었습니다 — 고친 게 아니라 고정한 것입니다. 마지막 '
    '행이 중요합니다: 0을 사주는 것은 enum이 아니라 ResponsiveScope입니다.',
  ),
  _rebuildRaceDemo(context),
  const DocSubheading('프레임 시간 — 실제 앱, A/B 교대 5쌍 중앙값'),
  const DocTable(
    headers: ['프레임당', '2.0', '모든 소비자 리빌드', '비율'],
    rows: [
      ['클래스 내', '3,447 µs', '4,835 µs', '1.47× (1.20–1.79)'],
      ['임계값 통과', '5,074 µs', '4,620 µs', '차이 측정 불가'],
      ['전체 드래그 500→1700dp', '2,548 µs', '3,204 µs', '1.27× (1.15–1.46)'],
    ],
  ),
  const Callout(
    '실제 앱에서 체감 이득은 합성 벤치마크의 3.6배가 아니라 약 1.3배입니다. 창 리사이즈는 '
    '아무 위젯도 리빌드되지 않아도 보이는 트리의 레이아웃 패스를 강제하고, 실제 앱에서는 '
    '레이아웃이 프레임 비용의 대부분입니다. 리빌드 횟수는 정확히 0이지만, 그게 차지하는 '
    '프레임 시간 몫은 소수입니다.',
    tone: CalloutTone.measured,
    title: '정직한 수치',
  ),
  const DocSubheading('노드 비용'),
  const DocTable(
    headers: ['래퍼', '추가 노드'],
    rows: [
      [
        '`paddingAll` `center` `align` `rounded` `backgroundColor` `width` `height` `size` `square` `constrained` `aspectRatio`',
        '1',
      ],
      ['`onTap` — GestureDetector가 3개를 더 펼칩니다', '4'],
      ['`.box(...)`, `Spacing`', '2'],
      [
        '텍스트 스타일링 7개, 조건부 확장, `Iterable.row`/`.column`, `Responsive.value`',
        '0',
      ],
    ],
  ),
  const DocText(
    '분류기 WindowSizeBreakpoints.resolve 자체는 호출당 3.6 ns라 병목이 되는 일이 '
    '없습니다. 그리고 .box는 트리를 얕게 하지 않습니다 — 클립을 맞춰 비교하면 체인이 '
    '3노드, .box가 4노드입니다. Container가 그 자체로 DecoratedBox·Padding·클립을 만드는 '
    '위젯이기 때문입니다.',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _rebuildRaceDemo(BuildContext context) => LiveDemo(
  code:
      "context.windowSize   // 클래스 의존 -> 드물게 리빌드\n"
      "context.windowWidth  // 너비 의존   -> 매 프레임",
  caption:
      '창 가장자리를 드래그해 보세요. 오른쪽 숫자는 계속 올라가고 왼쪽은 임계값을 넘을 때만 '
      '움직입니다. 두 카운터는 const라 바깥이 리빌드돼도 강제로 다시 그려지지 않습니다 — '
      '그게 없으면 둘이 똑같이 올라가 데모가 거짓말을 합니다.',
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
    '마이그레이션',
    subtitle: '1.x → 2.0. 함정이 하나 있고, 직관적인 쪽이 틀린 쪽입니다.',
  ),
  const Callout(
    '1.x는 세 버킷을 다섯 클래스에 걸쳐 썼습니다. mobile은 compact, tablet은 medium과 '
    'expanded, desktop은 large와 extraLarge였습니다. 따라서 3인자 호출은 compact: / '
    'medium: / large: 로 번역되고, 2.0의 캐스케이드가 expanded를 medium에서, extraLarge를 '
    'large에서 채워 1.x와 정확히 일치시킵니다. 1.x가 desktop:이라고 한 자리에 expanded:를 '
    '쓰면 840–1199dp에서 동작이 조용히 달라집니다.',
    tone: CalloutTone.warning,
    title: '한 클래스 어긋남',
  ),
  const DocTable(
    headers: ['1.x', '2.0'],
    rows: [
      ['`ScreenSize`', '`WindowSize`'],
      ['`ResponsiveScope.of(context)`', '`context.windowSize`'],
      [
        '`ResponsiveScope.dataOf(context)`',
        '`context.windowSize`와 `context.windowWidth`를 따로. 셋을 한꺼번에 의존하는 것이 2.0이 없앤 과다 구독입니다.',
      ],
      [
        '`ResponsiveScope.maybeOf`',
        '후속 없음 — `context.windowSize`는 null을 반환하지 않습니다',
      ],
      [
        '`breakpoints: const [600, 840, …]`',
        '`const [600.0, 840.0, …]` — List<double>',
      ],
      ['`size.isMobile`', '`size == WindowSize.compact`'],
      [
        '`size.isTablet`',
        '`size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)`',
      ],
      ['`size.isDesktop`', '`size.atLeast(WindowSize.large)`'],
      [
        '`Responsive.value(context, mobile: a, tablet: b, desktop: c)`',
        '`Responsive.value(context, compact: a, medium: b, large: c)`',
      ],
      [
        '`Responsive.when(context, mobile: A(), desktop: B())`',
        '`Responsive.widget(context, compact: () => A(), large: () => B())`',
      ],
      [
        '`ResponsiveBuilder(mobile: …, desktop: …)`',
        '`Responsive.widget(context, compact: …, large: …)`',
      ],
      ['`widget.hideOnMobile()`', '`widget.visibleFrom(WindowSize.medium)`'],
      ['`widget.hideOnDesktop()`', '`widget.visibleUpTo(WindowSize.expanded)`'],
      ['`widget.onMobile(f)`', '`widget.onAtMost(WindowSize.compact, f)`'],
      ['`widget.onDesktop(f)`', '`widget.onAtLeast(WindowSize.large, f)`'],
      [
        '`widget.onTablet(f)`',
        '밴드이므로 한 번 호출로는 불가: `size.atLeast(medium) && size.atMost(expanded)`로 분기',
      ],
      [
        '`widget.hideOnTablet()`',
        '그 밴드의 부정이라 서로 떨어진 두 구간입니다: `!(size.atLeast(medium) && size.atMost(expanded))`',
      ],
      [
        '`@ResponsiveView(breakpoints: […])` / `@BreakpointOverride([…])`',
        '삭제 — 스코프 한 곳에서 설정',
      ],
    ],
  ),
  const DocSubheading('대체 없이 삭제된 것'),
  const DocText(
    '0.1.x API(marginAll, String.text, gap 계열, ifTrue/ifFalse)와 프레임워크 내장 '
    'package:flutter/material.dart 테마 지원입니다. 후자는 2.0에서 조용히 폴백 '
    '타이포그래피로 떨어집니다 — 예외도 컴파일 에러도 없이 텍스트가 자기 테마를 잃습니다. '
    '올리기 전에 flutter pub add material_ui 후 '
    'dart fix --apply --code=migrate_design_widgets 를 실행하세요.',
  ),
  const Callout(
    '위 표는 test/responsive/migration_equivalence_test.dart가 1.1.0의 폴백 체인과 플래그 '
    '정의를 소스에서 전사해 모든 행을 다섯 클래스에서 대조합니다. 등가성 주장은 빌드를 '
    '깨뜨리지 않고 레이아웃만 조용히 바꾸는 유일한 종류의 문서 오류라서, 산문으로 두지 '
    '않았습니다.',
    tone: CalloutTone.measured,
    title: '이 표는 테스트로 고정돼 있습니다',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);
