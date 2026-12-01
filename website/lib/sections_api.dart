// 반응형 외 API 전체. 기능군마다 설명과 사용법, 실제 결과를 나란히 둡니다.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';
import 'l10n.dart';

/// `DesignSystemCatalog`를 채워 데모에 보여줄 것을 만듭니다.
///
/// `main`에서 한 번만 부릅니다. 카탈로그는 일부러 전역이고 추가만 가능한
/// 레지스트리입니다. 이걸 채워 줄 코드 생성 단계가 없기 때문입니다.
void registerCatalogSamples() {
  DesignSystemCatalog.clear();
  DesignSystemCatalog.register(
    name: 'PrimaryButton',
    category: 'actions',
    builder: (context) =>
        FilledButton(onPressed: () {}, child: const Text('OK')),
  );
  DesignSystemCatalog.register(
    name: 'SecondaryButton',
    category: 'actions',
    builder: (context) =>
        OutlinedButton(onPressed: () {}, child: const Text('Cancel')),
  );
  DesignSystemCatalog.register(
    name: 'StatusChip',
    category: 'feedback',
    builder: (context) => const Chip(label: Text('In progress')),
  );
  DesignSystemCatalog.register(
    name: 'Divider',
    builder: (context) => const SizedBox(width: 80, child: Divider()),
  );
}

// -------------------------------------------------------------------- text

Widget textSection(BuildContext context) => [
  const DocHeading(
    L(ko: '텍스트', en: 'Text', ja: 'テキスト', zh: '文本', es: 'Texto', fr: 'Texte'),
    subtitle: L(
      ko: 'String에서 바로 테마 텍스트를 만들고, 거기에 스타일을 이어 붙입니다.',
      en:
          'Theme-aware Text straight from a String, then style it by '
          'chaining.',
      ja:
          'String からそのままテーマ付きの Text を作り、スタイルをつないで'
          'いきます。',
      zh: '直接从 String 得到跟随主题的 Text，然后链式加样式。',
      es:
          'Text que sigue el tema directamente desde un String, y luego le '
          'encadenas estilos.',
      fr:
          'Un Text qui suit le thème directement depuis une String, puis des '
          'styles enchaînés.',
    ),
  ),
  const DocText(
    L(
      ko:
          'String에 붙는 확장 12개는 각각 테마 TextTheme의 슬롯 하나를 읽어 '
          'Text를 만듭니다. 패키지에서 앰비언트 테마를 읽는 건 이 12개뿐입니다. '
          '그 위에 Text 확장 7개를 이어 붙여 개별 속성을 덮어쓸 수 있고, 이쪽은 '
          '위젯 노드를 하나도 늘리지 않습니다. 스타일을 합쳐 Text를 다시 만들 '
          '뿐이기 때문입니다.',
      en:
          'Twelve extensions on String, one per TextTheme slot, each handing '
          'back a Text. They\'re the only APIs in the package that read the '
          'ambient theme. On top of them, seven extensions on Text override '
          'individual properties, and those add no widget nodes at all: they '
          'merge the style and rebuild the Text.',
      ja:
          'String に付く 12 の拡張は、それぞれテーマの TextTheme のスロットを'
          '一つ読んで Text を返します。パッケージ内でアンビエントテーマを読むのは'
          'この 12 個だけです。その上に Text 拡張が 7 つあり、個々のプロパティを'
          '上書きします。こちらはウィジェットノードを一切増やしません。'
          'スタイルをマージして Text を作り直すだけだからです。',
      zh:
          'String 上有 12 个扩展，各自读取主题 TextTheme 的一个槽位并返回 Text。'
          '它们是整个包里唯一会读取环境主题的 API。在此之上还有 7 个 Text 扩展'
          '用来覆盖单项属性，而且完全不增加 widget 节点：它们只是合并样式再重建 '
          'Text。',
      es:
          'Doce extensiones sobre String, una por cada slot del TextTheme, y '
          'cada una devuelve un Text. Son las únicas APIs del paquete que '
          'leen el tema ambiente. Encima de ellas, siete extensiones sobre '
          'Text sobrescriben propiedades sueltas, y esas no añaden ningún '
          'nodo: fusionan el estilo y reconstruyen el Text.',
      fr:
          'Douze extensions sur String, une par slot du TextTheme, chacune '
          'renvoyant un Text. Ce sont les seules API du paquet qui lisent le '
          'thème ambiant. Par-dessus, sept extensions sur Text remplacent '
          'des propriétés individuelles, et celles-là n\'ajoutent aucun '
          'nœud : elles fusionnent le style et reconstruisent le Text.',
    ),
  ),
  _textSlotsDemo(context),
  const DocSubheading(
    L(
      ko: '스타일 이어 붙이기 — 노드 0개',
      en: 'Chaining styles, zero nodes',
      ja: 'スタイルの連結 — ノード 0',
      zh: '链式样式 — 零节点',
      es: 'Encadenar estilos, cero nodos',
      fr: 'Enchaîner les styles, zéro nœud',
    ),
  ),
  _textStyleDemo(context),
  const Callout(
    L(
      ko:
          'Text.rich는 지원하지 않습니다. 체인이 TextSpan 안으로 스타일을 합칠 '
          '방법이 없어서이고, 디버그 빌드에서는 assert가 이유를 알려줍니다. '
          '원하는 스타일을 넣은 TextSpan을 직접 만드세요.',
      en:
          'Text.rich isn\'t supported. The chain has no way to merge into a '
          'TextSpan, and an assert says so in debug builds. Build the '
          'TextSpan with the style you want instead.',
      ja:
          'Text.rich には対応していません。チェーンが TextSpan の中へスタイルを'
          'マージする方法がないためで、デバッグビルドでは assert が理由を'
          '教えてくれます。欲しいスタイルを持たせた TextSpan を自分で組み立てて'
          'ください。',
      zh:
          '不支持 Text.rich。链式调用没有办法把样式合并进 TextSpan，调试构建里'
          '会有 assert 说明原因。请自己构造带上目标样式的 TextSpan。',
      es:
          'Text.rich no está soportado: la cadena no tiene forma de '
          'fusionarse dentro de un TextSpan, y un assert lo avisa en '
          'compilaciones de depuración. Construye tú el TextSpan con el '
          'estilo que quieras.',
      fr:
          'Text.rich n\'est pas pris en charge : la chaîne n\'a aucun moyen '
          'de fusionner dans un TextSpan, et un assert le signale en build '
          'de debug. Construisez vous-même le TextSpan avec le style voulu.',
    ),
    tone: CalloutTone.warning,
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _textSlotsDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// 슬롯 12개: headlineLarge … labelSmall',
    en:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// 12 slots: headlineLarge … labelSmall',
    ja:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// スロットは 12 個: headlineLarge … labelSmall',
    zh:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// 共 12 个槽位：headlineLarge … labelSmall',
    es:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// 12 slots: headlineLarge … labelSmall',
    fr:
        "'headlineSmall'.headlineSmall(context)\n"
        "'titleMedium'.titleMedium(context)\n"
        "'bodyMedium'.bodyMedium(context)\n"
        "'labelSmall'.labelSmall(context)\n"
        '// 12 slots : headlineLarge … labelSmall',
  ),
  caption: const L(
    ko: '앱바의 아이콘으로 테마를 바꿔 보세요. 네 줄이 전부 따라옵니다.',
    en: 'Switch the theme with the icon in the app bar and all four follow.',
    ja: 'アプリバーのアイコンでテーマを切り替えると、四行とも追従します。',
    zh: '用顶栏的图标切换主题，这四行都会跟着变。',
    es:
        'Cambia el tema con el icono de la barra superior y las cuatro '
        'líneas lo siguen.',
    fr:
        'Changez de thème avec l\'icône de la barre du haut : les quatre '
        'lignes suivent.',
  ),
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
  code: const L.same(
    "'Title'.titleLarge(context)\n"
    '    .fontSize(26)\n'
    '    .fontWeight(FontWeight.w800)\n'
    '    .textColor(scheme.primary)\n'
    '    .letterSpacing(-0.5)\n'
    '\n'
    "'Body'.bodyMedium(context)\n"
    '    .lineHeight(1.9)\n'
    '    .italic()\n'
    '    .underline()',
  ),
  caption: const L(
    ko:
        '멤버 7개: fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
    en:
        'Seven members: fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
    ja:
        'メンバーは 7 つ: fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
    zh:
        '七个成员：fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
    es:
        'Siete miembros: fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
    fr:
        'Sept membres : fontSize · fontWeight · textColor · letterSpacing · '
        'lineHeight · italic · underline',
  ),
  child: Builder(
    builder: (c) => [
      const L(
            ko: '제목',
            en: 'Title',
            ja: 'タイトル',
            zh: '标题',
            es: 'Título',
            fr: 'Titre',
          )(c)
          .titleLarge(c)
          .fontSize(26)
          .fontWeight(FontWeight.w800)
          .textColor(Theme.of(c).colorScheme.primary)
          .letterSpacing(-0.5),
      const L(
        ko: '본문 — 줄 간격, 기울임, 밑줄까지 이어 붙였습니다',
        en: 'Body — line height, italic and underline, all chained',
        ja: '本文 — 行間・斜体・下線まで連結しています',
        zh: '正文 — 行高、斜体、下划线，全是链式加上去的',
        es: 'Cuerpo: interlineado, cursiva y subrayado, todo encadenado',
        fr: 'Corps : interligne, italique et souligné, tout enchaîné',
      )(c).bodyMedium(c).lineHeight(1.9).italic().underline(),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

// ------------------------------------------------------------------ layout

Widget layoutSection(BuildContext context) => [
  const DocHeading(
    L(
      ko: '레이아웃과 여백',
      en: 'Layout & spacing',
      ja: 'レイアウトと余白',
      zh: '布局与间距',
      es: 'Disposición y espaciado',
      fr: 'Disposition et espacement',
    ),
    subtitle: L(
      ko: 'Widget에 붙는 기본 래퍼들. 하나당 노드 하나씩이고, onTap만 넷입니다.',
      en:
          'The basic wrappers on Widget: one node each, except onTap, which '
          'costs four.',
      ja:
          'Widget に付く基本のラッパー。1 つにつきノード 1 つで、onTap だけ 4 '
          'つです。',
      zh: 'Widget 上的基础包装。每个一个节点，只有 onTap 是四个。',
      es:
          'Los envoltorios básicos sobre Widget: un nodo cada uno, salvo '
          'onTap, que cuesta cuatro.',
      fr:
          'Les enveloppes de base sur Widget : un nœud chacune, sauf onTap '
          'qui en coûte quatre.',
    ),
  ),
  _paddingDemo(context),
  const DocSubheading(
    L(
      ko: '정렬과 flex',
      en: 'Alignment and flex',
      ja: '配置と flex',
      zh: '对齐与 flex',
      es: 'Alineación y flex',
      fr: 'Alignement et flex',
    ),
  ),
  _alignDemo(context),
  const DocSubheading(
    L(ko: '탭', en: 'Taps', ja: 'タップ', zh: '点击', es: 'Toques', fr: 'Appuis'),
  ),
  _tapDemo(context),
  const Callout(
    L(
      ko:
          'onTap은 노드가 4개입니다. GestureDetector가 RawGestureDetector, '
          '_GestureSemantics, Listener로 펼쳐지기 때문입니다. 여기 나오는 다른 '
          '래퍼는 전부 1개입니다. 긴 리스트의 행마다 붙이기 전에 알아둘 만한 '
          '값입니다.',
      en:
          'onTap costs four nodes, because GestureDetector inflates to '
          'RawGestureDetector, _GestureSemantics and Listener. Every other '
          'wrapper here costs one. Worth knowing before you put it on every '
          'row of a long list.',
      ja:
          'onTap はノード 4 つです。GestureDetector が RawGestureDetector・'
          '_GestureSemantics・Listener に展開されるためです。ここに出てくる'
          '他のラッパーはすべて 1 つです。長いリストの各行に付ける前に知って'
          'おくとよい数字です。',
      zh:
          'onTap 要 4 个节点，因为 GestureDetector 会展开成 RawGestureDetector、'
          '_GestureSemantics 和 Listener。这里其他包装都只要 1 个。在给长列表的'
          '每一行都加上它之前，值得先知道这个数。',
      es:
          'onTap cuesta cuatro nodos, porque GestureDetector se despliega en '
          'RawGestureDetector, _GestureSemantics y Listener. Los demás '
          'envoltorios de aquí cuestan uno. Conviene saberlo antes de '
          'ponerlo en cada fila de una lista larga.',
      fr:
          'onTap coûte quatre nœuds, car GestureDetector se déploie en '
          'RawGestureDetector, _GestureSemantics et Listener. Toutes les '
          'autres enveloppes ici en coûtent une. Bon à savoir avant de le '
          'poser sur chaque ligne d\'une longue liste.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '측정값',
      en: 'Measured',
      ja: '実測値',
      zh: '实测',
      es: 'Medido',
      fr: 'Mesuré',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _paddingDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'widget.paddingAll(16)\n'
    'widget.paddingSymmetric(horizontal: 24, vertical: 8)\n'
    'widget.paddingOnly(left: 32, top: 4)',
  ),
  caption: const L(
    ko: '테두리가 래퍼의 바깥 경계이고, 색 상자가 자식입니다.',
    en: 'The outline is the wrapper; the coloured square is the child.',
    ja: '枠線がラッパーの外周、色の付いた四角が子です。',
    zh: '外框是包装本身，彩色方块是子节点。',
    es: 'El contorno es el envoltorio; el cuadrado de color es el hijo.',
    fr:
        'Le contour, c\'est l\'enveloppe ; le carré coloré, c\'est '
        'l\'enfant.',
  ),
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
              border: Border.all(color: Theme.of(c).colorScheme.outline),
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
  code: const L(
    ko:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// Row나 Column 안에서\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
    en:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// Inside a Row or a Column\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
    ja:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// Row や Column の中で\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
    zh:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// 在 Row 或 Column 里\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
    es:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// Dentro de un Row o un Column\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
    fr:
        'widget.center()\n'
        'widget.align(Alignment.bottomRight)\n'
        '\n'
        '// Dans un Row ou un Column\n'
        'widget.expanded()            // flex 1\n'
        'widget.flex(2, fit: FlexFit.tight)',
  ),
  caption: const L(
    ko:
        '위 두 상자는 같은 120×56 틀 안에서 정렬만 다릅니다. 아래는 1 : 2 '
        '비율입니다.',
    en:
        'The two boxes differ only in alignment inside the same 120×56 frame. '
        'Below them, a 1 : 2 split.',
    ja:
        '上の二つは同じ 120×56 の枠の中で配置だけが違います。下は 1 : 2 の'
        '比率です。',
    zh:
        '上面两个方块在同一个 120×56 的框里，只有对齐方式不同。下面是 1 : 2 的'
        '分配。',
    es:
        'Las dos cajas solo se diferencian en la alineación dentro del mismo '
        'marco de 120×56. Debajo, un reparto 1 : 2.',
    fr:
        'Les deux boîtes ne diffèrent que par l\'alignement dans le même '
        'cadre de 120×56. En dessous, un partage 1 : 2.',
  ),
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
  code: const L.same(
    'widget.onTap(() => setState(() => taps++))\n'
    'widget.onTap(handler, behavior: HitTestBehavior.translucent)',
  ),
  caption: const L(
    ko: '실제로 눌러 보세요.',
    en: 'Go ahead and tap it.',
    ja: '実際に押してみてください。',
    zh: '点一下试试。',
    es: 'Venga, tócalo.',
    fr: 'Allez-y, appuyez.',
  ),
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
    L(
          ko: '눌러보세요 ($taps회)',
          en: 'Tap me ($taps)',
          ja: '押してみて（$taps 回）',
          zh: '点我（$taps 次）',
          es: 'Tócame ($taps)',
          fr: 'Appuyez ($taps)',
        )(context)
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
    L(
      ko: '크기',
      en: 'Sizing',
      ja: 'サイズ指定',
      zh: '尺寸',
      es: 'Tamaño',
      fr: 'Dimensions',
    ),
    subtitle: L(
      ko: 'SizedBox, ConstrainedBox, AspectRatio를 짧게 쓰는 방법.',
      en: 'Short forms for SizedBox, ConstrainedBox and AspectRatio.',
      ja: 'SizedBox・ConstrainedBox・AspectRatio の短い書き方。',
      zh: 'SizedBox、ConstrainedBox、AspectRatio 的简写。',
      es: 'Formas cortas de SizedBox, ConstrainedBox y AspectRatio.',
      fr: 'Formes courtes pour SizedBox, ConstrainedBox et AspectRatio.',
    ),
  ),
  const Callout(
    L(
      ko:
          'width와 height는 SizedBox와 Image에서 가려집니다. 두 타입이 '
          'width/height를 인스턴스 필드로 이미 들고 있어서, 확장이 아니라 필드가 '
          '선택되기 때문입니다. Padding이나 Center로 한 번 감싼 뒤에 이어 '
          '붙이세요.',
      en:
          'width and height are shadowed on SizedBox and Image, because those '
          'types already expose width and height as instance fields and the '
          'field wins over the extension. Wrap them once, in a Padding or a '
          'Center, before you chain.',
      ja:
          'width と height は SizedBox と Image では隠れます。この二つの型は '
          'width/height をインスタンスフィールドとして既に持っており、拡張'
          'ではなくフィールドが選ばれるためです。Padding や Center で一度'
          '包んでから連結してください。',
      zh:
          '在 SizedBox 和 Image 上，width 和 height 会被遮蔽：这两个类型本身就有 '
          'width/height 实例字段，字段优先于扩展。先用 Padding 或 Center 包一层'
          '再链式调用。',
      es:
          'width y height quedan ocultos en SizedBox e Image, porque esos '
          'tipos ya exponen width y height como campos de instancia y el '
          'campo gana a la extensión. Envuélvelos una vez, en un Padding o '
          'un Center, antes de encadenar.',
      fr:
          'width et height sont masqués sur SizedBox et Image : ces types '
          'exposent déjà width et height comme champs d\'instance, et le '
          'champ l\'emporte sur l\'extension. Enveloppez-les une fois, dans '
          'un Padding ou un Center, avant d\'enchaîner.',
    ),
    tone: CalloutTone.warning,
  ),
  _sizingDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _sizingDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'widget.width(120)\n'
    'widget.height(40)\n'
    'widget.size(90, 40)\n'
    'widget.square(40)\n'
    'widget.constrained(maxWidth: 160)\n'
    'widget.aspectRatio(2)',
  ),
  caption: const L(
    ko: '같은 ColoredBox에 크기 확장을 하나씩 적용한 결과입니다.',
    en: 'The same ColoredBox under four different sizing extensions.',
    ja: '同じ ColoredBox に、サイズ系の拡張を一つずつ適用した結果です。',
    zh: '同一个 ColoredBox，分别套上不同的尺寸扩展。',
    es: 'El mismo ColoredBox bajo cuatro extensiones de tamaño distintas.',
    fr:
        'Le même ColoredBox sous quatre extensions de dimension '
        'différentes.',
  ),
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
  const DocHeading(
    L(
      ko: '장식 — .box',
      en: 'Decoration — .box',
      ja: '装飾 — .box',
      zh: '装饰 — .box',
      es: 'Decoración — .box',
      fr: 'Décoration — .box',
    ),
    subtitle: L(
      ko: '여백, 배경, 그라디언트, 테두리, 모서리, 그림자를 한 번에.',
      en:
          'Padding, background, gradient, border, radius and shadow in one '
          'call.',
      ja: '余白・背景・グラデーション・枠線・角丸・影を一度に。',
      zh: '内边距、背景、渐变、边框、圆角、阴影，一次搞定。',
      es:
          'Relleno, fondo, degradado, borde, radio y sombra en una sola '
          'llamada.',
      fr:
          'Rembourrage, fond, dégradé, bordure, rayon et ombre en un seul '
          'appel.',
    ),
  ),
  const DocText(
    L(
      ko:
          '.box는 여러 장식을 호출 한 번으로 설정합니다. 그리고 테두리, '
          '그라디언트, 그림자를 표현할 수 있는 유일한 스타일링 확장입니다. '
          '체인으로는 이 셋을 못 만듭니다.',
      en:
          '.box sets several decorations from one call site, and it\'s the '
          'only styling extension that can express a border, a gradient or a '
          'shadow at all. The chain can\'t reach any of those.',
      ja:
          '.box は複数の装飾を一度の呼び出しで設定します。そして枠線・'
          'グラデーション・影を表現できる唯一のスタイリング拡張でもあります。'
          'チェーンではこの三つに手が届きません。',
      zh:
          '.box 一次调用就能设置多种装饰，而且它是唯一能表达边框、渐变和阴影的'
          '样式扩展。链式写法这三样都够不着。',
      es:
          '.box fija varias decoraciones desde un solo sitio, y es la única '
          'extensión de estilo capaz de expresar un borde, un degradado o '
          'una sombra. La cadena no llega a ninguna de las tres.',
      fr:
          '.box définit plusieurs décorations en un seul appel, et c\'est la '
          'seule extension de style capable d\'exprimer une bordure, un '
          'dégradé ou une ombre. La chaîne n\'atteint aucune des trois.',
    ),
  ),
  _boxDemo(context),
  const Callout(
    L(
      ko:
          '.box는 트리를 얕게 만들지 않습니다. 자식을 똑같이 클립하는 형태끼리 '
          '비교하면 .paddingAll().backgroundColor().rounded() 체인이 3노드, '
          '.box(...)가 4노드입니다. Container 자체가 DecoratedBox와 Padding과 '
          '클립을 만드는 위젯이기 때문입니다. .box를 쓰는 이유는 호출 지점이 '
          '하나이고 표현할 수 있는 범위가 넓어서입니다. 깊이가 목적이라면 '
          'DecoratedBox를 직접 쓰세요. 클립까지 포함해 3노드입니다.',
      en:
          '.box does not give you a shallower tree. Comparing only forms that '
          'clip the child the same way, the chain '
          '.paddingAll().backgroundColor().rounded() is 3 nodes and .box(...) '
          'is 4, because Container is itself a widget that builds a '
          'DecoratedBox, a Padding and a clip. Use .box because it\'s one '
          'call site and reaches further. If depth is the goal, write the '
          'DecoratedBox yourself: 3 nodes, clip included.',
      ja:
          '.box はツリーを浅くしません。子を同じようにクリップする形同士で'
          '比べると、.paddingAll().backgroundColor().rounded() のチェーンが 3 '
          'ノード、.box(...) が 4 ノードです。Container 自体が DecoratedBox と '
          'Padding とクリップを作るウィジェットだからです。.box を使う理由は、'
          '呼び出し箇所が一つで、表現できる範囲が広いことです。深さが目的なら '
          'DecoratedBox を自分で書いてください。クリップ込みで 3 ノードです。',
      zh:
          '.box 不会让树更浅。只比较以同样方式裁剪子节点的写法，'
          '.paddingAll().backgroundColor().rounded() 链是 3 个节点，.box(...) '
          '是 4 个，因为 Container 本身就是一个会构建 DecoratedBox、Padding 和'
          '裁剪的 widget。用 .box 的理由是调用点只有一个、能表达的东西更多。'
          '如果目标是层级深度，就自己写 DecoratedBox：含裁剪共 3 个节点。',
      es:
          '.box no te da un árbol más plano. Comparando solo formas que '
          'recortan al hijo igual, la cadena '
          '.paddingAll().backgroundColor().rounded() son 3 nodos y .box(...) '
          'son 4, porque Container es en sí un widget que construye un '
          'DecoratedBox, un Padding y un recorte. Usa .box porque es un solo '
          'punto de llamada y llega más lejos. Si lo que buscas es '
          'profundidad, escribe tú el DecoratedBox: 3 nodos, recorte '
          'incluido.',
      fr:
          '.box ne donne pas un arbre plus plat. À rognage identique, la '
          'chaîne .paddingAll().backgroundColor().rounded() fait 3 nœuds et '
          '.box(...) en fait 4, parce que Container est lui-même un widget '
          'qui construit un DecoratedBox, un Padding et un rognage. Utilisez '
          '.box parce qu\'il tient en un appel et va plus loin. Si c\'est la '
          'profondeur qui compte, écrivez le DecoratedBox vous-même : 3 '
          'nœuds, rognage compris.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '측정값 — 흔한 오해',
      en: 'Measured — a common misconception',
      ja: '実測値 — よくある誤解',
      zh: '实测 — 一个常见误解',
      es: 'Medido: un malentendido habitual',
      fr: 'Mesuré : une idée reçue courante',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _boxDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// gradient를 주면 color보다 우선합니다\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
    en:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// gradient takes precedence over color\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
    ja:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// gradient を渡すと color より優先されます\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
    zh:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// 传了 gradient 就会盖过 color\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
    es:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// gradient tiene prioridad sobre color\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
    fr:
        'content.box(\n'
        '  padding: const EdgeInsets.all(14),\n'
        '  color: scheme.surfaceContainerHighest,\n'
        '  radius: 12,\n'
        '  border: Border.all(color: scheme.outline),\n'
        '  boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],\n'
        ')\n'
        '\n'
        '// gradient prend le pas sur color\n'
        'content.box(gradient: LinearGradient(...), radius: 12)',
  ),
  caption: const L(
    ko: '왼쪽은 테두리와 그림자, 오른쪽은 그라디언트입니다.',
    en: 'Border and shadow on the left, a gradient on the right.',
    ja: '左が枠線と影、右がグラデーションです。',
    zh: '左边是边框加阴影，右边是渐变。',
    es: 'Borde y sombra a la izquierda, un degradado a la derecha.',
    fr: 'Bordure et ombre à gauche, un dégradé à droite.',
  ),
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
    L(
      ko: '컬렉션과 간격',
      en: 'Collections & gaps',
      ja: 'コレクションと間隔',
      zh: '集合与间隔',
      es: 'Colecciones y huecos',
      fr: 'Collections et espaces',
    ),
    subtitle: L(
      ko: '리스트에서 Row나 Column을 만들고, 사이에 이름 있는 간격을 둡니다.',
      en:
          'Build a Row or a Column from a list, and put a named gap between '
          'things.',
      ja: 'リストから Row や Column を作り、間に名前の付いた間隔を置きます。',
      zh: '从列表直接做出 Row 或 Column，并在之间放一个有名字的间隔。',
      es:
          'Construye un Row o un Column desde una lista y pon un hueco con '
          'nombre entre las cosas.',
      fr:
          'Construisez un Row ou un Column depuis une liste, et placez un '
          'espace nommé entre les éléments.',
    ),
  ),
  const DocText(
    L(
      ko:
          'Iterable<Widget>.row와 .column은 자기 노드를 더하지 않습니다. '
          '직접 썼을 Row나 Column을 대신 만들어 줄 뿐입니다. spacing이 들어 '
          '있어서 사이사이에 SizedBox를 끼워 넣을 필요도 없습니다.',
      en:
          'Iterable<Widget>.row and .column add no node of their own: they '
          'build the Row or Column you would have written anyway. spacing is '
          'built in, so you don\'t thread SizedBoxes between the children.',
      ja:
          'Iterable<Widget>.row と .column は自前のノードを足しません。自分で'
          '書いたであろう Row や Column を代わりに作るだけです。spacing が'
          '組み込まれているので、子の間に SizedBox を挟む必要もありません。',
      zh:
          'Iterable<Widget>.row 和 .column 不会增加自己的节点，只是替你构建本来'
          '就要写的 Row 或 Column。spacing 是内置的，不用再往子节点之间塞 '
          'SizedBox。',
      es:
          'Iterable<Widget>.row y .column no añaden ningún nodo propio: '
          'construyen el Row o el Column que ibas a escribir igualmente. '
          'spacing viene incorporado, así que no hay que ir intercalando '
          'SizedBox entre los hijos.',
      fr:
          'Iterable<Widget>.row et .column n\'ajoutent aucun nœud propre : '
          'ils construisent le Row ou le Column que vous auriez écrit de '
          'toute façon. spacing est intégré, donc pas besoin de glisser des '
          'SizedBox entre les enfants.',
    ),
  ),
  _collectionDemo(context),
  const DocSubheading(
    L(
      ko: 'Spacing 위젯',
      en: 'The Spacing widget',
      ja: 'Spacing ウィジェット',
      zh: 'Spacing 组件',
      es: 'El widget Spacing',
      fr: 'Le widget Spacing',
    ),
  ),
  _spacingDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _collectionDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    '[a, b, c].row(spacing: 8)\n'
    '[a, b, c].column(\n'
    '  spacing: 4,\n'
    '  crossAxisAlignment: CrossAxisAlignment.start,\n'
    ')',
  ),
  caption: const L(
    ko:
        '파라미터는 네 개입니다. mainAxisAlignment, crossAxisAlignment, '
        'mainAxisSize, spacing.',
    en:
        'Four parameters: mainAxisAlignment, crossAxisAlignment, mainAxisSize '
        'and spacing.',
    ja:
        'パラメータは四つです。mainAxisAlignment・crossAxisAlignment・'
        'mainAxisSize・spacing。',
    zh:
        '四个参数：mainAxisAlignment、crossAxisAlignment、mainAxisSize、'
        'spacing。',
    es:
        'Cuatro parámetros: mainAxisAlignment, crossAxisAlignment, '
        'mainAxisSize y spacing.',
    fr:
        'Quatre paramètres : mainAxisAlignment, crossAxisAlignment, '
        'mainAxisSize et spacing.',
  ),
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
  code: const L(
    ko:
        'const Spacing(w: 16)      // 가로 간격\n'
        'const Spacing(h: 16)      // 세로 간격\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
    en:
        'const Spacing(w: 16)      // horizontal gap\n'
        'const Spacing(h: 16)      // vertical gap\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
    ja:
        'const Spacing(w: 16)      // 横の間隔\n'
        'const Spacing(h: 16)      // 縦の間隔\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
    zh:
        'const Spacing(w: 16)      // 水平间隔\n'
        'const Spacing(h: 16)      // 垂直间隔\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
    es:
        'const Spacing(w: 16)      // hueco horizontal\n'
        'const Spacing(h: 16)      // hueco vertical\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
    fr:
        'const Spacing(w: 16)      // espace horizontal\n'
        'const Spacing(h: 16)      // espace vertical\n'
        'Spacing.square(24)\n'
        'Spacing.horizontal(8)\n'
        'Spacing.vertical(8)\n'
        'Spacing.none()',
  ),
  caption: const L(
    ko:
        '간격이 8, 24, 48로 커집니다. 노드는 2개입니다. 위젯과 그것이 만드는 '
        'SizedBox.',
    en:
        'The gaps grow 8, 24, 48. Two nodes: the widget plus the SizedBox it '
        'builds.',
    ja:
        '間隔が 8・24・48 と広がります。ノードは 2 つ、ウィジェットとそれが作る '
        'SizedBox です。',
    zh: '间隔依次是 8、24、48。两个节点：组件本身，加上它构建的 SizedBox。',
    es:
        'Los huecos crecen 8, 24, 48. Dos nodos: el widget más el SizedBox '
        'que construye.',
    fr:
        'Les espaces passent à 8, 24, 48. Deux nœuds : le widget et le '
        'SizedBox qu\'il construit.',
  ),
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
  const DocHeading(
    L(
      ko: '조건부',
      en: 'Conditionals',
      ja: '条件分岐',
      zh: '条件渲染',
      es: 'Condicionales',
      fr: 'Conditions',
    ),
    subtitle: L(
      ko: '보이기와 숨기기, 조건부 변환, 값으로 분기. 전부 노드 0개입니다.',
      en:
          'Show or hide, transform on a condition, dispatch on a value. All '
          'of them cost zero nodes.',
      ja: '表示と非表示、条件付きの変換、値による分岐。どれもノード 0 です。',
      zh: '显示或隐藏、按条件变换、按值分发。全都是零节点。',
      es:
          'Mostrar u ocultar, transformar según una condición, despachar '
          'según un valor. Todas cuestan cero nodos.',
      fr:
          'Afficher ou masquer, transformer sous condition, aiguiller selon '
          'une valeur. Toutes coûtent zéro nœud.',
    ),
  ),
  const DocText(
    L(
      ko:
          'visible은 조건이 참이면 위젯 자신을, 거짓이면 SizedBox.shrink를 '
          '돌려줍니다. onTrue와 onFalse는 조건이 맞을 때만 변환을 적용하고 '
          '아니면 위젯을 그대로 돌려주므로, 자기 노드를 더하지 않습니다. '
          'when은 Map을 받아 여러 조건을 한 식으로 묶어 줍니다.',
      en:
          'visible returns the widget itself when the condition holds and a '
          'SizedBox.shrink when it doesn\'t. onTrue and onFalse apply the '
          'transform only when the condition matches and hand the widget '
          'back untouched otherwise, so neither adds a node. when takes a '
          'Map, which lets several conditions read as one expression.',
      ja:
          'visible は条件が真ならウィジェット自身を、偽なら SizedBox.shrink を'
          '返します。onTrue と onFalse は条件が合うときだけ変換を適用し、'
          'それ以外はウィジェットをそのまま返すので、自前のノードを足しません。'
          'when は Map を取り、複数の条件を一つの式として読めるようにします。',
      zh:
          'visible 在条件成立时返回 widget 本身，不成立时返回 SizedBox.shrink。'
          'onTrue 和 onFalse 只在条件匹配时应用变换，否则原样返回，所以都不增加'
          '节点。when 接收一个 Map，让多个条件读起来像一个表达式。',
      es:
          'visible devuelve el propio widget cuando la condición se cumple y '
          'un SizedBox.shrink cuando no. onTrue y onFalse aplican la '
          'transformación solo si la condición encaja y devuelven el widget '
          'intacto en caso contrario, así que ninguna añade un nodo. when '
          'recibe un Map, con lo que varias condiciones se leen como una '
          'sola expresión.',
      fr:
          'visible renvoie le widget lui-même quand la condition est vraie, '
          'et un SizedBox.shrink sinon. onTrue et onFalse n\'appliquent la '
          'transformation que si la condition correspond et rendent le '
          'widget intact autrement : aucune des deux n\'ajoute de nœud. when '
          'prend une Map, ce qui fait lire plusieurs conditions comme une '
          'seule expression.',
    ),
  ),
  const _ConditionalPlayground(),
  const DocSubheading(
    L(
      ko: 'WhenWidget — 값으로 분기',
      en: 'WhenWidget — dispatch on a value',
      ja: 'WhenWidget — 値で分岐する',
      zh: 'WhenWidget — 按值分发',
      es: 'WhenWidget: despachar según un valor',
      fr: 'WhenWidget : aiguiller selon une valeur',
    ),
  ),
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
      code: const L.same(
        'widget.visible(on)\n'
        'widget.onTrue(on, (w) => w.backgroundColor(yellow))\n'
        'widget.onFalse(on, (w) => w.paddingAll(16))\n'
        'widget.when({\n'
        '  on: (w) => w.rounded(16),\n'
        '})',
      ),
      caption: const L(
        ko: '스위치를 켰다 껐다 하면서 네 줄이 각각 어떻게 반응하는지 보세요.',
        en:
            'Flip the switch and watch each of the four lines react '
            'differently.',
        ja:
            'スイッチを入れたり切ったりして、四行がそれぞれどう反応するか'
            '見てください。',
        zh: '拨动开关，看这四行各自是怎么反应的。',
        es:
            'Dale al interruptor y observa cómo reacciona cada una de las '
            'cuatro líneas.',
        fr:
            'Actionnez l\'interrupteur et observez la réaction de chacune '
            'des quatre lignes.',
      ),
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
          const L(
                ko: 'onTrue — 배경이 생깁니다',
                en: 'onTrue — gains a background',
                ja: 'onTrue — 背景が付きます',
                zh: 'onTrue — 多出一层背景',
                es: 'onTrue: gana un fondo',
                fr: 'onTrue : gagne un fond',
              )(context)
              .bodySmall(context)
              .onTrue(
                on,
                (w) =>
                    w.paddingAll(4).backgroundColor(scheme.tertiaryContainer),
              ),
          const L(
            ko: 'onFalse — 끄면 여백이 붙습니다',
            en: 'onFalse — padded when off',
            ja: 'onFalse — オフのとき余白が付きます',
            zh: 'onFalse — 关掉时加内边距',
            es: 'onFalse: con relleno al apagar',
            fr: 'onFalse : rembourré quand c\'est éteint',
          )(context).bodySmall(context).onFalse(on, (w) => w.paddingAll(12)),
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
  code: const L(
    ko:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('대기 중'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('알 수 없음'),\n"
        ')',
    en:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('idle'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('unknown'),\n"
        ')',
    ja:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('待機中'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('不明'),\n"
        ')',
    zh:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('空闲'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('未知'),\n"
        ')',
    es:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('en reposo'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('desconocido'),\n"
        ')',
    fr:
        'WhenWidget<Status>(\n'
        '  value: status,\n'
        '  cases: {\n'
        "    Status.idle: () => const Text('au repos'),\n"
        '    Status.loading: () => const CircularProgressIndicator(),\n'
        '    Status.done: () => const Icon(Icons.check),\n'
        '  },\n'
        "  orElse: () => const Text('inconnu'),\n"
        ')',
  ),
  caption: const L(
    ko: '값이 어느 case에도 걸리지 않으면 orElse가 쓰입니다.',
    en: 'When the value matches no case, orElse is used.',
    ja: '値がどの case にも当たらないときは orElse が使われます。',
    zh: '当取值没有匹配到任何 case 时，就用 orElse。',
    es: 'Cuando el valor no encaja en ningún case, se usa orElse.',
    fr: 'Quand la valeur ne correspond à aucun case, orElse est utilisé.',
  ),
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
        0: () => const L(
          ko: '대기 중',
          en: 'idle',
          ja: '待機中',
          zh: '空闲',
          es: 'en reposo',
          fr: 'au repos',
        )(context).bodyMedium(context),
        1: () => const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        2: () => const Icon(Icons.check_circle, color: Colors.green),
      },
      orElse: () => const L(
        ko: 'orElse — 어느 case에도 없는 값',
        en: 'orElse — no matching case',
        ja: 'orElse — どの case にも一致しない値',
        zh: 'orElse — 没有匹配的 case',
        es: 'orElse: ningún case coincide',
        fr: 'orElse : aucun case ne correspond',
      )(context).bodyMedium(context).textColor(Colors.orange),
    ),
  ].column(crossAxisAlignment: CrossAxisAlignment.start);
}

// ------------------------------------------------------------------ tokens

Widget tokensSection(BuildContext context) => [
  const DocHeading(
    L(
      ko: '토큰과 카탈로그',
      en: 'Tokens & catalog',
      ja: 'トークンとカタログ',
      zh: '令牌与目录',
      es: 'Tokens y catálogo',
      fr: 'Tokens et catalogue',
    ),
    subtitle: L(
      ko: '여백과 모서리를 한 곳에서, 컴포넌트 목록은 코드 생성 없이.',
      en:
          'Spacing and radius from one place; a component inventory with no '
          'codegen.',
      ja: '余白と角丸を一か所で。コンポーネント一覧はコード生成なしで。',
      zh: '间距和圆角集中在一处，组件清单不需要代码生成。',
      es:
          'Espaciado y radios desde un solo sitio; un inventario de '
          'componentes sin generación de código.',
      fr:
          'Espacements et rayons au même endroit ; un inventaire de '
          'composants sans génération de code.',
    ),
  ),
  const DocText(
    L(
      ko:
          'DesignTokensScope를 앱 루트에 한 번 두면 그 아래 모든 위젯이 같은 '
          '스케일을 읽습니다. 스코프가 없을 때 of는 DesignTokens.fallback을 '
          '돌려주므로 설정하기 전에도 크래시하지 않고, maybeOf는 스코프가 실제로 '
          '있는지 알려줍니다.',
      en:
          'Put a DesignTokensScope at the root once and everything below '
          'reads the same scales. With no scope present, of hands back '
          'DesignTokens.fallback, so nothing crashes before you\'ve '
          'configured anything, and maybeOf tells you whether a scope is '
          'actually there.',
      ja:
          'DesignTokensScope をルートに一度置けば、その下のすべてが同じ'
          'スケールを読みます。スコープがない場合、of は '
          'DesignTokens.fallback を返すので、設定前でもクラッシュしません。'
          'スコープが実際にあるかどうかは maybeOf で分かります。',
      zh:
          '在根部放一个 DesignTokensScope，下面所有东西就读同一套比例。没有 '
          'scope 时，of 会返回 DesignTokens.fallback，所以在你配置之前也不会崩；'
          'maybeOf 则告诉你 scope 到底在不在。',
      es:
          'Pon un DesignTokensScope en la raíz una vez y todo lo de abajo lee '
          'las mismas escalas. Si no hay scope, of devuelve '
          'DesignTokens.fallback, así que nada peta antes de que configures '
          'nada, y maybeOf te dice si el scope existe de verdad.',
      fr:
          'Posez un DesignTokensScope à la racine une fois et tout ce qui est '
          'en dessous lit les mêmes échelles. Sans scope, of renvoie '
          'DesignTokens.fallback : rien ne plante avant que vous ayez '
          'configuré quoi que ce soit, et maybeOf vous dit si un scope est '
          'réellement présent.',
    ),
  ),
  _scalesDemo(context),
  const DocSubheading(
    L(
      ko: '카탈로그 — register / entries / byCategory',
      en: 'Catalog — register / entries / byCategory',
      ja: 'カタログ — register / entries / byCategory',
      zh: '目录 — register / entries / byCategory',
      es: 'Catálogo: register / entries / byCategory',
      fr: 'Catalogue : register / entries / byCategory',
    ),
  ),
  const DocText(
    L(
      ko:
          '@DesignSystemComponent 마커는 읽는 사람과 IDE 검색을 위한 표시이고, '
          '런타임 목록은 DesignSystemCatalog가 맡습니다. build_runner도 '
          'dart:mirrors도 쓰지 않으니 등록은 직접 해야 합니다.',
      en:
          'The @DesignSystemComponent marker is for readers and IDE search; '
          'the runtime inventory is DesignSystemCatalog\'s job. There\'s no '
          'build_runner and no dart:mirrors, so registration is explicit.',
      ja:
          '@DesignSystemComponent のマーカーは読み手と IDE 検索のための印で、'
          '実行時の一覧は DesignSystemCatalog の担当です。build_runner も '
          'dart:mirrors も使わないので、登録は明示的に行います。',
      zh:
          '@DesignSystemComponent 标记是给读代码的人和 IDE 搜索用的，运行期清单'
          '由 DesignSystemCatalog 负责。这里既没有 build_runner 也没有 '
          'dart:mirrors，所以注册要自己写。',
      es:
          'El marcador @DesignSystemComponent es para quien lee y para la '
          'búsqueda del IDE; el inventario en tiempo de ejecución lo lleva '
          'DesignSystemCatalog. No hay build_runner ni dart:mirrors, así que '
          'el registro es explícito.',
      fr:
          'Le marqueur @DesignSystemComponent s\'adresse aux lecteurs et à la '
          'recherche de l\'IDE ; l\'inventaire à l\'exécution est le travail '
          'de DesignSystemCatalog. Pas de build_runner ni de dart:mirrors : '
          'l\'enregistrement est explicite.',
    ),
  ),
  _catalogDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _scalesDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'final t = DesignTokensScope.of(context);\n'
    't.space.xs  //  4      t.radius.sm   //   4\n'
    't.space.sm  //  8      t.radius.md   //   8\n'
    't.space.md  // 16      t.radius.lg   //  16\n'
    't.space.lg  // 24      t.radius.pill // 999\n'
    't.space.xl  // 32\n'
    't.space.xxl // 48',
  ),
  caption: const L(
    ko: '여백 여섯 단위와 모서리 네 단위를 실제 값 그대로 그렸습니다.',
    en:
        'Six spacing units and four radius units, drawn at their real '
        'values.',
    ja: '余白 6 単位と角丸 4 単位を、実際の値のまま描いています。',
    zh: '六个间距单位和四个圆角单位，按真实数值画出来。',
    es:
        'Seis unidades de espaciado y cuatro de radio, dibujadas con sus '
        'valores reales.',
    fr:
        'Six unités d\'espacement et quatre de rayon, dessinées à leurs '
        'valeurs réelles.',
  ),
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
  code: const L(
    ko:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // 카테고리별로 묶기',
    en:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // grouped by category',
    ja:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // カテゴリごとにまとめる',
    zh:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // 按分类归组',
    es:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // agrupado por categoría',
    fr:
        'DesignSystemCatalog.register(\n'
        "  name: 'PrimaryButton',\n"
        "  category: 'actions',\n"
        '  builder: (context) => const PrimaryButton(),\n'
        ');\n'
        '\n'
        'for (final e in DesignSystemCatalog.entries)\n'
        '  GalleryTile(entry: e);\n'
        '\n'
        'DesignSystemCatalog.byCategory  // regroupé par catégorie',
  ),
  caption: const L(
    ko:
        '이 페이지가 시작할 때 네 개를 등록했고, 아래는 byCategory로 묶어 그린 '
        '것입니다.',
    en:
        'This page registered four entries at startup; below, they\'re '
        'grouped with byCategory.',
    ja:
        'このページは起動時に四つ登録しており、下はそれを byCategory で'
        'まとめて描いたものです。',
    zh: '本页在启动时注册了四个条目，下面是用 byCategory 归组后画出来的。',
    es:
        'Esta página registró cuatro entradas al arrancar; debajo están '
        'agrupadas con byCategory.',
    fr:
        'Cette page a enregistré quatre entrées au démarrage ; ci-dessous, '
        'elles sont regroupées avec byCategory.',
  ),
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
