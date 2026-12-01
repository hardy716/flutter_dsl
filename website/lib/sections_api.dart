// 반응형 외 API 전체. 각 기능군마다 설명 · 사용법 · 실제 결과가 나란히 놓입니다.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';

/// Fills `DesignSystemCatalog` so its demo has something to show.
///
/// Called once from `main`. The catalog is a global, append-only registry on
/// purpose — there is no codegen step to populate it.
void registerCatalogSamples() {
  DesignSystemCatalog.clear();
  DesignSystemCatalog.register(
    name: 'PrimaryButton',
    category: 'actions',
    builder: (context) =>
        FilledButton(onPressed: () {}, child: const Text('확인')),
  );
  DesignSystemCatalog.register(
    name: 'SecondaryButton',
    category: 'actions',
    builder: (context) =>
        OutlinedButton(onPressed: () {}, child: const Text('취소')),
  );
  DesignSystemCatalog.register(
    name: 'StatusChip',
    category: 'feedback',
    builder: (context) => const Chip(label: Text('진행 중')),
  );
  DesignSystemCatalog.register(
    name: 'Divider',
    builder: (context) => const SizedBox(width: 80, child: Divider()),
  );
}

// -------------------------------------------------------------------- text

Widget textSection(BuildContext context) => [
  const DocHeading(
    '텍스트',
    subtitle: 'String에서 바로 테마 텍스트를 만들고, Text에 스타일을 체이닝합니다.',
  ),
  const DocText(
    'String에 붙는 12개 확장은 각각 테마의 TextTheme 슬롯 하나를 읽어 Text를 만듭니다. '
    '패키지에서 앰비언트 테마를 읽는 것은 이 12개뿐입니다. 그 위에 Text 확장 7개를 '
    '체이닝해 개별 속성을 덮어쓸 수 있고, 이쪽은 위젯 노드를 추가하지 않습니다 — '
    '스타일을 병합해 Text를 다시 만들 뿐입니다.',
  ),
  _textSlotsDemo(context),
  const DocSubheading('스타일 체이닝 — 노드 0개'),
  _textStyleDemo(context),
  const Callout(
    'Text.rich는 지원하지 않습니다. 체인이 TextSpan을 병합할 방법이 없기 때문이고, '
    '디버그 빌드에서 assert가 메시지와 함께 알려줍니다. 원하는 스타일을 가진 TextSpan을 '
    '직접 구성하세요.',
    tone: CalloutTone.warning,
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _textSlotsDemo(BuildContext context) => LiveDemo(
  code:
      "'headlineSmall'.headlineSmall(context)\n"
      "'titleMedium'.titleMedium(context)\n"
      "'bodyMedium'.bodyMedium(context)\n"
      "'labelSmall'.labelSmall(context)\n"
      "// 12개 슬롯: headlineLarge … labelSmall",
  caption: '테마를 바꾸면(우측 상단 아이콘) 이 네 줄이 전부 따라 바뀝니다.',
  child: Builder(
    builder: (c) => [
      'headlineSmall'.headlineSmall(c),
      'titleMedium'.titleMedium(c),
      'bodyMedium'.bodyMedium(c),
      'labelSmall'.labelSmall(c),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4),
  ),
);

Widget _textStyleDemo(BuildContext context) => LiveDemo(
  code:
      "'제목'.titleLarge(context)\n"
      "    .fontSize(26)\n"
      "    .fontWeight(FontWeight.w800)\n"
      "    .textColor(scheme.primary)\n"
      "    .letterSpacing(-0.5)\n"
      "\n"
      "'본문'.bodyMedium(context)\n"
      "    .lineHeight(1.9)\n"
      "    .italic()\n"
      "    .underline()",
  caption: '7개 멤버: fontSize · fontWeight · textColor · letterSpacing · lineHeight · italic · underline',
  child: Builder(
    builder: (c) => [
      '제목'
          .titleLarge(c)
          .fontSize(26)
          .fontWeight(FontWeight.w800)
          .textColor(Theme.of(c).colorScheme.primary)
          .letterSpacing(-0.5),
      '본문 — 줄 간격과 기울임, 밑줄까지 체이닝'
          .bodyMedium(c)
          .lineHeight(1.9)
          .italic()
          .underline(),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

// ------------------------------------------------------------------ layout

Widget layoutSection(BuildContext context) => [
  const DocHeading(
    '레이아웃 · 여백',
    subtitle: 'Widget에 붙는 기본 래퍼들. 각각 노드 하나를 추가합니다 — onTap만 넷.',
  ),
  _paddingDemo(context),
  const DocSubheading('정렬과 Flex'),
  _alignDemo(context),
  const DocSubheading('탭 처리'),
  _tapDemo(context),
  const Callout(
    'onTap은 노드 4개입니다 — GestureDetector가 RawGestureDetector · _GestureSemantics · '
    'Listener로 펼쳐지기 때문입니다. 나머지 래퍼는 모두 1개입니다. 긴 리스트의 각 행에 '
    '넣기 전에 알아둘 값입니다.',
    tone: CalloutTone.measured,
    title: '측정값',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _paddingDemo(BuildContext context) => LiveDemo(
  code:
      "widget.paddingAll(16)\n"
      "widget.paddingSymmetric(horizontal: 24, vertical: 8)\n"
      "widget.paddingOnly(left: 32, top: 4)",
  caption: '점선 테두리가 래퍼의 바깥 경계, 색 상자가 자식입니다.',
  child: Builder(
    builder: (c) {
      Widget sample(String label, Widget Function(Widget) wrap) => Row(
        children: [
          SizedBox(
            width: 170,
            child: label
                .bodySmall(c)
                .textColor(Theme.of(c).colorScheme.onSurfaceVariant),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(c).colorScheme.outline,
                style: BorderStyle.solid,
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: wrap(
              ColoredBox(color: Theme.of(c).colorScheme.primary).square(18),
            ),
          ),
        ],
      );
      return [
        sample('paddingAll(16)', (w) => w.paddingAll(16)),
        sample(
          'paddingSymmetric(h:24, v:8)',
          (w) => w.paddingSymmetric(horizontal: 24, vertical: 8),
        ),
        sample(
          'paddingOnly(left:32, top:4)',
          (w) => w.paddingOnly(left: 32, top: 4),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8);
    },
  ),
);

Widget _alignDemo(BuildContext context) => LiveDemo(
  code:
      "widget.center()\n"
      "widget.align(Alignment.bottomRight)\n"
      "\n"
      "// Row/Column 안에서\n"
      "widget.expanded()            // flex 1\n"
      "widget.flex(2, fit: FlexFit.tight)",
  caption: '위 두 상자는 같은 120×56 영역 안에서 정렬만 다릅니다. 아래는 1 : 2 비율입니다.',
  child: Builder(
    builder: (c) {
      Widget frame(Widget child) => SizedBox(
        width: 120,
        height: 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(c).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(6),
          ),
          child: child,
        ),
      );
      return [
        [
          frame(const SampleBox('center').center()),
          const Spacing(w: 10),
          frame(const SampleBox('bottomRight').align(Alignment.bottomRight)),
        ].row(),
        const Spacing(h: 4),
        SizedBox(
          height: 32,
          child: Row(
            children: [
              ColoredBox(color: Theme.of(c).colorScheme.primary).expanded(),
              const Spacing(w: 6),
              ColoredBox(color: Theme.of(c).colorScheme.tertiary)
                  .flex(2, fit: FlexFit.tight),
            ],
          ),
        ),
        'expanded() : flex(2) = 1 : 2'
            .bodySmall(c)
            .textColor(Theme.of(c).colorScheme.onSurfaceVariant),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6);
    },
  ),
);

Widget _tapDemo(BuildContext context) => LiveDemo(
  code:
      "widget.onTap(() => setState(() => taps++))\n"
      "widget.onTap(handler, behavior: HitTestBehavior.translucent)",
  caption: '실제로 눌러 보세요.',
  child: const _TapCounter(),
);

class _TapCounter extends StatefulWidget {
  const _TapCounter();

  @override
  State<_TapCounter> createState() => _TapCounterState();
}

class _TapCounterState extends State<_TapCounter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => [
    '눌러보세요 — $taps회'
        .bodyMedium(context)
        .box(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          color: Theme.of(context).colorScheme.secondaryContainer,
          radius: 8,
        )
        .onTap(() => setState(() => taps++)),
  ].column(crossAxisAlignment: CrossAxisAlignment.start);
}

// ------------------------------------------------------------------ sizing

Widget sizingSection(BuildContext context) => [
  const DocHeading(
    '크기',
    subtitle: 'SizedBox · ConstrainedBox · AspectRatio의 짧은 형태.',
  ),
  const Callout(
    'width와 height는 SizedBox와 Image에서는 가려집니다 — 그 타입들이 width/height를 '
    '인스턴스 필드로 이미 가지고 있어서 확장이 아니라 필드가 선택되기 때문입니다. '
    'Padding이나 Center로 한 번 감싼 뒤 체이닝하세요.',
    tone: CalloutTone.warning,
  ),
  _sizingDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _sizingDemo(BuildContext context) => LiveDemo(
  code:
      "widget.width(120)\n"
      "widget.height(40)\n"
      "widget.size(90, 40)\n"
      "widget.square(40)\n"
      "widget.constrained(maxWidth: 160)\n"
      "widget.aspectRatio(2)",
  caption: '같은 ColoredBox에 각각 다른 크기 확장을 적용한 결과입니다.',
  child: Builder(
    builder: (c) {
      Widget box([Color? color]) =>
          ColoredBox(color: color ?? Theme.of(c).colorScheme.primary);
      Widget labelled(String label, Widget child) => [
        label.labelSmall(c).textColor(Theme.of(c).colorScheme.onSurfaceVariant),
        child,
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 3);

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: [
          labelled('width(120)', box().width(120).height(22)),
          labelled('size(90, 40)', box(Colors.teal).size(90, 40)),
          labelled('square(40)', box(Colors.orange).square(40)),
          labelled(
            'aspectRatio(2)',
            box(Colors.purple).aspectRatio(2).width(90),
          ),
        ].row(spacing: 16, crossAxisAlignment: CrossAxisAlignment.end),
      );
    },
  ),
);

// --------------------------------------------------------------- decoration

Widget decorationSection(BuildContext context) => [
  const DocHeading('장식 — .box', subtitle: '여백·배경·그라디언트·테두리·반경·그림자를 한 번에.'),
  const DocText(
    '.box는 여러 장식을 호출 한 번으로 설정합니다. 그리고 border·gradient·shadow를 '
    '표현할 수 있는 유일한 스타일링 확장입니다 — 체인으로는 불가능합니다.',
  ),
  _boxDemo(context),
  const Callout(
    '.box는 트리를 얕게 하지 않습니다. 클립을 맞춰 비교하면 '
    '.paddingAll().backgroundColor().rounded() 체인이 3노드, .box(...)가 4노드입니다 — '
    'Container가 그 자체로 DecoratedBox·Padding·클립을 만드는 위젯이기 때문입니다. '
    '.box를 쓰는 이유는 호출 지점이 하나이고 표현력이 넓다는 것이며, 깊이가 목적이라면 '
    'DecoratedBox를 직접 쓰세요(클립 포함 3노드).',
    tone: CalloutTone.measured,
    title: '측정값 — 흔한 오해',
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _boxDemo(BuildContext context) => LiveDemo(
  code:
      "content.box(\n"
      "  padding: const EdgeInsets.all(14),\n"
      "  color: scheme.surfaceContainerHighest,\n"
      "  radius: 12,\n"
      "  border: Border.all(color: scheme.outline),\n"
      "  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n"
      ")\n"
      "\n"
      "// gradient는 color를 대체합니다\n"
      "content.box(gradient: LinearGradient(...), radius: 12)",
  caption: '왼쪽은 테두리와 그림자, 오른쪽은 그라디언트입니다.',
  child: Builder(
    builder: (c) {
      final scheme = Theme.of(c).colorScheme;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: [
          'border + shadow'
              .bodySmall(c)
              .box(
                padding: const EdgeInsets.all(14),
                color: scheme.surfaceContainerHighest,
                radius: 12,
                border: Border.all(color: scheme.outline),
                boxShadow: const [
                  BoxShadow(blurRadius: 8, color: Colors.black26),
                ],
              ),
          'gradient'
              .bodySmall(c)
              .textColor(Colors.white)
              .box(
                padding: const EdgeInsets.all(14),
                gradient: LinearGradient(
                  colors: [scheme.primary, scheme.tertiary],
                ),
                radius: 12,
              ),
        ].row(spacing: 12),
      );
    },
  ),
);

// --------------------------------------------------------------- collection

Widget collectionSection(BuildContext context) => [
  const DocHeading(
    '컬렉션 · 간격',
    subtitle: '리스트에서 Row/Column을 만들고, 이름 있는 간격을 넣습니다.',
  ),
  const DocText(
    'Iterable<Widget>.row와 .column은 자기 노드를 추가하지 않습니다 — 직접 썼을 Row나 '
    'Column을 대신 만들 뿐입니다. spacing이 내장되어 있어 사이사이 SizedBox를 끼우지 '
    '않아도 됩니다.',
  ),
  _collectionDemo(context),
  const DocSubheading('Spacing 위젯'),
  _spacingDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _collectionDemo(BuildContext context) => LiveDemo(
  code:
      "[a, b, c].row(spacing: 8)\n"
      "[a, b, c].column(\n"
      "  spacing: 4,\n"
      "  crossAxisAlignment: CrossAxisAlignment.start,\n"
      ")",
  caption: 'mainAxisAlignment · crossAxisAlignment · mainAxisSize · spacing 네 파라미터를 받습니다.',
  child: Builder(
    builder: (c) => [
      [
        const SampleBox('a'),
        const SampleBox('b', color: Colors.teal),
        const SampleBox('c', color: Colors.orange),
      ].row(spacing: 8),
      const Spacing(h: 6),
      [
        'first'.bodySmall(c).fontWeight(FontWeight.w700),
        'second'.bodySmall(c),
        'third'.bodySmall(c),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4),
    ].column(crossAxisAlignment: CrossAxisAlignment.start),
  ),
);

Widget _spacingDemo(BuildContext context) => LiveDemo(
  code:
      "const Spacing(w: 16)      // 가로 간격\n"
      "const Spacing(h: 16)      // 세로 간격\n"
      "Spacing.square(24)\n"
      "Spacing.horizontal(8)\n"
      "Spacing.vertical(8)\n"
      "Spacing.none()",
  caption: '간격이 8 · 24 · 48로 커집니다. 노드 2개(위젯 + 그것이 만드는 SizedBox).',
  child: Builder(
    builder: (c) {
      Widget dot() =>
          ColoredBox(color: Theme.of(c).colorScheme.primary).square(20);
      return Row(
        children: [
          dot(),
          const Spacing(w: 8),
          dot(),
          const Spacing(w: 24),
          dot(),
          const Spacing(w: 48),
          dot(),
        ],
      );
    },
  ),
);

// -------------------------------------------------------------- conditional

Widget conditionalSection(BuildContext context) => [
  const DocHeading('조건부', subtitle: '보이기/숨기기, 조건부 변환, 값으로 분기. 전부 노드 0개.'),
  const DocText(
    'visible은 조건이 참이면 위젯 자신을, 거짓이면 SizedBox.shrink를 돌려줍니다. '
    'onTrue와 onFalse는 조건이 맞을 때만 변환을 적용하고, 아닐 때는 위젯을 그대로 '
    '돌려줍니다 — 자기 노드를 추가하지 않습니다. when은 Map으로 여러 조건을 한 번에 '
    '씁니다.',
  ),
  const _ConditionalPlayground(),
  const DocSubheading('WhenWidget — 값으로 분기'),
  _whenWidgetDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

class _ConditionalPlayground extends StatefulWidget {
  const _ConditionalPlayground();

  @override
  State<_ConditionalPlayground> createState() => _ConditionalPlaygroundState();
}

class _ConditionalPlaygroundState extends State<_ConditionalPlayground> {
  bool on = true;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LiveDemo(
      code:
          "widget.visible(on)\n"
          "widget.onTrue(on, (w) => w.backgroundColor(yellow))\n"
          "widget.onFalse(on, (w) => w.paddingAll(16))\n"
          "widget.when({\n"
          "  on: (w) => w.rounded(16),\n"
          "})",
      caption: '스위치를 켜고 끄면서 네 줄이 각각 어떻게 반응하는지 보세요.',
      child: [
        Row(
          children: [
            Switch(value: on, onChanged: (v) => setState(() => on = v)),
            const Spacing(w: 8),
            'on = $on'.bodyMedium(context).fontWeight(FontWeight.w700),
          ],
        ),
        const Spacing(h: 4),
        [
          'visible(on)'.bodySmall(context).visible(on),
          'onTrue — 배경이 붙음'
              .bodySmall(context)
              .onTrue(
                on,
                (w) =>
                    w.paddingAll(4).backgroundColor(scheme.tertiaryContainer),
              ),
          'onFalse — 꺼지면 여백'
              .bodySmall(context)
              .onFalse(on, (w) => w.paddingAll(12)),
          'when({on: rounded})'
              .bodySmall(context)
              .paddingAll(6)
              .backgroundColor(scheme.secondaryContainer)
              .when({on: (w) => w.rounded(16)}),
        ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
      ].column(crossAxisAlignment: CrossAxisAlignment.start),
    );
  }
}

Widget _whenWidgetDemo(BuildContext context) => LiveDemo(
  code:
      "WhenWidget<Status>(\n"
      "  value: status,\n"
      "  cases: {\n"
      "    Status.idle: () => const Text('대기'),\n"
      "    Status.loading: () => const CircularProgressIndicator(),\n"
      "    Status.done: () => const Icon(Icons.check),\n"
      "  },\n"
      "  orElse: () => const Text('알 수 없음'),\n"
      ")",
  caption: '값이 어느 case에도 없으면 orElse가 쓰입니다.',
  child: const _WhenWidgetDemo(),
);

class _WhenWidgetDemo extends StatefulWidget {
  const _WhenWidgetDemo();

  @override
  State<_WhenWidgetDemo> createState() => _WhenWidgetDemoState();
}

class _WhenWidgetDemoState extends State<_WhenWidgetDemo> {
  int value = 0;

  @override
  Widget build(BuildContext context) => [
    SegmentedButton<int>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: 0, label: Text('0')),
        ButtonSegment(value: 1, label: Text('1')),
        ButtonSegment(value: 2, label: Text('2')),
        ButtonSegment(value: 9, label: Text('9')),
      ],
      selected: {value},
      onSelectionChanged: (s) => setState(() => value = s.first),
    ),
    const Spacing(h: 8),
    WhenWidget<int>(
      value: value,
      cases: {
        0: () => '대기'.bodyMedium(context),
        1: () => const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        2: () => const Icon(Icons.check_circle, color: Colors.green),
      },
      orElse: () =>
          'orElse — case에 없는 값'.bodyMedium(context).textColor(Colors.orange),
    ),
  ].column(crossAxisAlignment: CrossAxisAlignment.start);
}

// ------------------------------------------------------------------ tokens

Widget tokensSection(BuildContext context) => [
  const DocHeading(
    '디자인 토큰 · 카탈로그',
    subtitle: '여백과 반경을 한 곳에서, 컴포넌트 목록을 코드 생성 없이.',
  ),
  const DocText(
    'DesignTokensScope를 앱 루트에 한 번 두면 아래 모든 위젯이 같은 스케일을 읽습니다. '
    '스코프가 없으면 of는 DesignTokens.fallback을 돌려주므로 설정 전에도 크래시하지 '
    '않고, maybeOf는 스코프가 실제로 있는지 알려줍니다.',
  ),
  _scalesDemo(context),
  const DocSubheading('카탈로그 — register / entries / byCategory'),
  const DocText(
    '@DesignSystemComponent 마커는 읽는 사람과 IDE 검색을 위한 표시이고, 런타임 목록은 '
    'DesignSystemCatalog가 담당합니다. build_runner도 dart:mirrors도 쓰지 않으므로 '
    '등록은 명시적입니다.',
  ),
  _catalogDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _scalesDemo(BuildContext context) => LiveDemo(
  code:
      "final t = DesignTokensScope.of(context);\n"
      "t.space.xs  //  4      t.radius.sm  //   4\n"
      "t.space.sm  //  8      t.radius.md  //   8\n"
      "t.space.md  // 16      t.radius.lg  //  16\n"
      "t.space.lg  // 24      t.radius.pill // 999\n"
      "t.space.xl  // 32\n"
      "t.space.xxl // 48",
  caption: '여섯 개의 여백 단위와 네 개의 반경 단위를 실제 값으로 그린 것입니다.',
  child: Builder(
    builder: (c) {
      final t = DesignTokensScope.of(c);
      final scheme = Theme.of(c).colorScheme;
      Widget spaceBar(String label, double v) => Row(
        children: [
          SizedBox(width: 70, child: label.labelSmall(c)),
          ColoredBox(color: scheme.primary).size(v, 12),
          const Spacing(w: 6),
          '$v'.labelSmall(c).textColor(scheme.onSurfaceVariant),
        ],
      );
      Widget radiusChip(String label, double r) => label
          .labelSmall(c)
          .box(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            color: scheme.secondaryContainer,
            radius: r,
          );
      return [
        spaceBar('space.xs', t.space.xs),
        spaceBar('space.sm', t.space.sm),
        spaceBar('space.md', t.space.md),
        spaceBar('space.lg', t.space.lg),
        spaceBar('space.xl', t.space.xl),
        spaceBar('space.xxl', t.space.xxl),
        const Spacing(h: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: [
            radiusChip('radius.sm', t.radius.sm),
            radiusChip('radius.md', t.radius.md),
            radiusChip('radius.lg', t.radius.lg),
            radiusChip('radius.pill', t.radius.pill),
          ].row(spacing: 8),
        ),
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4);
    },
  ),
);

Widget _catalogDemo(BuildContext context) => LiveDemo(
  code:
      "DesignSystemCatalog.register(\n"
      "  name: 'PrimaryButton',\n"
      "  category: 'actions',\n"
      "  builder: (context) => const PrimaryButton(),\n"
      ");\n"
      "\n"
      "for (final e in DesignSystemCatalog.entries)\n"
      "  GalleryTile(entry: e);\n"
      "\n"
      "DesignSystemCatalog.byCategory  // 카테고리별 묶음",
  caption: '이 페이지가 시작할 때 네 개를 등록했고, 아래는 byCategory로 묶어 그린 것입니다.',
  child: Builder(
    builder: (c) {
      final grouped = DesignSystemCatalog.byCategory;
      return [
        '${DesignSystemCatalog.entries.length} components registered'
            .bodySmall(c)
            .textColor(Theme.of(c).colorScheme.onSurfaceVariant),
        const Spacing(h: 4),
        for (final entry in grouped.entries)
          [
                entry.key.labelSmall(c).fontWeight(FontWeight.w700),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: [
                    for (final e in entry.value) Builder(builder: e.builder),
                  ].row(spacing: 8),
                ),
              ]
              .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4)
              .paddingOnly(bottom: 8),
      ].column(crossAxisAlignment: CrossAxisAlignment.start);
    },
  ),
);
