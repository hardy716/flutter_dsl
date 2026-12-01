// 반응형 기능 섹션과, 사이드바가 쓰는 2단 구조.
//
// 데모는 전부 살아 있습니다. 창을 줄이면 이 페이지가 같이 반응합니다. 문서가
// 설명하는 패키지를 그대로 쓰고 있기 때문입니다.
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

  /// 펼침 상태를 기억하는 키. 라벨은 언어에 따라 바뀌므로 쓸 수 없습니다.
  /// 라벨로 기억하면 언어를 바꾸는 순간 열어둔 그룹이 전부 닫힙니다.
  final String id;
  final L label;
  final IconData icon;
  final List<DocSection> sections;
}

/// 열여섯 섹션을 여섯 그룹으로.
final docGroups = <DocGroup>[
  DocGroup(
    id: 'start',
    label: const L(
      ko: '시작하기',
      en: 'Getting started',
      ja: 'はじめに',
      zh: '开始使用',
      es: 'Primeros pasos',
      fr: 'Démarrer',
    ),
    icon: Icons.play_arrow_outlined,
    sections: [
      DocSection(
        id: 'overview',
        label: const L(
          ko: '개요',
          en: 'Overview',
          ja: '概要',
          zh: '概览',
          es: 'Resumen',
          fr: 'Vue d\'ensemble',
        ),
        build: _overview,
      ),
      DocSection(
        id: 'install',
        label: const L(
          ko: '설치와 설정',
          en: 'Install & set up',
          ja: 'インストールと設定',
          zh: '安装与配置',
          es: 'Instalación y configuración',
          fr: 'Installation et configuration',
        ),
        build: _start,
      ),
    ],
  ),
  DocGroup(
    id: 'responsive',
    label: const L(
      ko: '반응형',
      en: 'Responsive',
      ja: 'レスポンシブ',
      zh: '响应式',
      es: 'Diseño adaptable',
      fr: 'Adaptatif',
    ),
    icon: Icons.aspect_ratio_outlined,
    sections: [
      DocSection(
        id: 'windowsize',
        label: const L.same('WindowSize'),
        build: _windowSize,
      ),
      DocSection(
        id: 'facade',
        // 그룹의 영어 라벨과 같은 글자를 쓰면 사이드바에 같은 단어가 두 줄
        // 연속으로 서고, 빵조각이 'Responsive › Responsive'가 됩니다.
        label: const L(
          ko: 'Responsive 파사드',
          en: 'The Responsive facade',
          ja: 'Responsive ファサード',
          zh: 'Responsive 门面',
          es: 'La fachada Responsive',
          fr: 'La façade Responsive',
        ),
        build: _facade,
      ),
      DocSection(
        id: 'visibility',
        label: const L(
          ko: '보이기와 변환',
          en: 'Visibility & transforms',
          ja: '表示と変換',
          zh: '显隐与变换',
          es: 'Visibilidad y transformaciones',
          fr: 'Visibilité et transformations',
        ),
        build: _visibility,
      ),
      DocSection(
        id: 'constraint',
        label: const L.same('ConstraintScope'),
        build: _constraint,
      ),
      DocSection(
        // 'layout'은 스타일링 그룹의 섹션이 이미 쓰고 있습니다. id는 펼침
        // 상태를 기억하는 키라 그룹을 넘어 유일해야 합니다.
        id: 'grid',
        label: const L(
          ko: '그리드와 패널',
          en: 'Grid & panes',
          ja: 'グリッドとペイン',
          zh: '网格与分栏',
          es: 'Rejilla y paneles',
          fr: 'Grille et volets',
        ),
        build: _gridPanes,
      ),
      DocSection(
        id: 'perf',
        label: const L(
          ko: '성능',
          en: 'Performance',
          ja: 'パフォーマンス',
          zh: '性能',
          es: 'Rendimiento',
          fr: 'Performances',
        ),
        build: _perf,
      ),
    ],
  ),
  DocGroup(
    id: 'styling',
    label: const L(
      ko: '스타일링',
      en: 'Styling',
      ja: 'スタイリング',
      zh: '样式',
      es: 'Estilos',
      fr: 'Styles',
    ),
    icon: Icons.palette_outlined,
    sections: [
      DocSection(
        id: 'text',
        label: const L(
          ko: '텍스트',
          en: 'Text',
          ja: 'テキスト',
          zh: '文本',
          es: 'Texto',
          fr: 'Texte',
        ),
        build: textSection,
      ),
      DocSection(
        id: 'layout',
        label: const L(
          ko: '레이아웃과 여백',
          en: 'Layout & spacing',
          ja: 'レイアウトと余白',
          zh: '布局与间距',
          es: 'Disposición y espaciado',
          fr: 'Disposition et espacement',
        ),
        build: layoutSection,
      ),
      DocSection(
        id: 'sizing',
        label: const L(
          ko: '크기',
          en: 'Sizing',
          ja: 'サイズ指定',
          zh: '尺寸',
          es: 'Tamaño',
          fr: 'Dimensions',
        ),
        build: sizingSection,
      ),
      DocSection(
        id: 'decoration',
        label: const L(
          ko: '장식 · .box',
          en: 'Decoration · .box',
          ja: '装飾 · .box',
          zh: '装饰 · .box',
          es: 'Decoración · .box',
          fr: 'Décoration · .box',
        ),
        build: decorationSection,
      ),
    ],
  ),
  DocGroup(
    id: 'utilities',
    label: const L(
      ko: '유틸리티',
      en: 'Utilities',
      ja: 'ユーティリティ',
      zh: '实用工具',
      es: 'Utilidades',
      fr: 'Utilitaires',
    ),
    icon: Icons.handyman_outlined,
    sections: [
      DocSection(
        id: 'collection',
        label: const L(
          ko: '컬렉션과 간격',
          en: 'Collections & gaps',
          ja: 'コレクションと間隔',
          zh: '集合与间隔',
          es: 'Colecciones y huecos',
          fr: 'Collections et espaces',
        ),
        build: collectionSection,
      ),
      DocSection(
        id: 'conditional',
        label: const L(
          ko: '조건부',
          en: 'Conditionals',
          ja: '条件分岐',
          zh: '条件渲染',
          es: 'Condicionales',
          fr: 'Conditions',
        ),
        build: conditionalSection,
      ),
    ],
  ),
  DocGroup(
    id: 'design-system',
    label: const L(
      ko: '디자인 시스템',
      en: 'Design system',
      ja: 'デザインシステム',
      zh: '设计系统',
      es: 'Sistema de diseño',
      fr: 'Design system',
    ),
    icon: Icons.category_outlined,
    sections: [
      DocSection(
        id: 'tokens',
        label: const L(
          ko: '토큰과 카탈로그',
          en: 'Tokens & catalog',
          ja: 'トークンとカタログ',
          zh: '令牌与目录',
          es: 'Tokens y catálogo',
          fr: 'Tokens et catalogue',
        ),
        build: tokensSection,
      ),
    ],
  ),
  DocGroup(
    id: 'upgrading',
    label: const L(
      ko: '업그레이드',
      en: 'Upgrading',
      ja: 'アップグレード',
      zh: '升级',
      es: 'Actualizar',
      fr: 'Mise à niveau',
    ),
    icon: Icons.swap_horiz_outlined,
    sections: [
      DocSection(
        id: 'migrate',
        label: const L(
          ko: '1.x에서 2.0으로',
          en: 'From 1.x to 2.0',
          ja: '1.x から 2.0 へ',
          zh: '从 1.x 到 2.0',
          es: 'De 1.x a 2.0',
          fr: 'De 1.x à 2.0',
        ),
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
    L(
      ko: '개요',
      en: 'Overview',
      ja: '概要',
      zh: '概览',
      es: 'Resumen',
      fr: 'Vue d\'ensemble',
    ),
    subtitle: L(
      ko:
          'mobile · tablet · desktop 세 가지 대신, Material 3의 창 크기 클래스 다섯 '
          '가지를 씁니다.',
      en:
          'Five Material 3 window size classes in place of mobile, tablet and '
          'desktop.',
      ja:
          'mobile・tablet・desktop の三つに代えて、Material 3 のウィンドウサイズ'
          'クラス五つを使います。',
      zh: '用 Material 3 的五个窗口尺寸类别，取代 mobile、tablet、desktop 三种。',
      es:
          'Cinco clases de tamaño de ventana de Material 3 en lugar de mobile, '
          'tablet y desktop.',
      fr:
          'Cinq classes de taille de fenêtre Material 3 à la place de mobile, '
          'tablet et desktop.',
    ),
  ),
  const DocText(
    L(
      ko:
          '1.x는 mobile, tablet, desktop 세 갈래로 분기했습니다. Flutter 공식 '
          '가이드는 "device type and app window size aren\'t really strongly '
          'connected"라고 못 박으면서 기기 종류를 검사하지 말라고 합니다. 더 '
          '현실적인 문제는 따로 있었습니다. 이름이 세 개뿐이면 medium과 '
          'expanded를 구별할 방법이 없는데, 그 구별이야말로 Material 3 윈도우잉이 '
          '가져온 핵심입니다.',
      en:
          '1.x branched three ways: mobile, tablet, desktop. Official Flutter '
          'guidance is blunt about this — "device type and app window size '
          'aren\'t really strongly connected" — and tells you not to check '
          'what device you\'re on. The practical problem was worse, though. '
          'With only three names there was no way to tell medium from '
          'expanded, and that distinction is the whole point of Material 3 '
          'windowing.',
      ja:
          '1.x は mobile・tablet・desktop の三分岐でした。Flutter の公式ガイドは '
          '"device type and app window size aren\'t really strongly '
          'connected" と明言し、端末の種類で分岐しないよう求めています。ただ、'
          'より現実的な問題は別にありました。名前が三つしかないと medium と '
          'expanded を区別できません。その区別こそ Material 3 のウィンドウイングが'
          '持ち込んだ核心です。',
      zh:
          '1.x 分成三路：mobile、tablet、desktop。Flutter 官方指南说得很直白，'
          '"device type and app window size aren\'t really strongly '
          'connected"，并且不建议去判断设备类型。更实际的问题在别处：只有三个名字，'
          '就无法区分 medium 和 expanded，而这正是 Material 3 窗口化带来的关键。',
      es:
          '1.x se bifurcaba en tres: mobile, tablet, desktop. La guía oficial '
          'de Flutter lo dice sin rodeos — "device type and app window size '
          'aren\'t really strongly connected" — y desaconseja comprobar en '
          'qué dispositivo estás. El problema práctico era peor: con solo '
          'tres nombres no había forma de distinguir medium de expanded, y '
          'esa distinción es justo lo que aporta el sistema de ventanas de '
          'Material 3.',
      fr:
          '1.x se ramifiait en trois : mobile, tablet, desktop. Le guide '
          'officiel de Flutter est catégorique — "device type and app window '
          'size aren\'t really strongly connected" — et déconseille de '
          'tester le type d\'appareil. Le problème concret était pire : avec '
          'trois noms seulement, impossible de distinguer medium '
          'd\'expanded, alors que c\'est précisément ce qu\'apporte le '
          'fenêtrage Material 3.',
    ),
  ),
  const Callout(
    L(
      ko:
          '1.x 소스를 확인해 보면 ScreenSize.expanded와 extraLarge는 분류기가 값을 '
          '만들어내는 자리에만 있고, 그 값을 쓰는 자리는 한 군데도 없었습니다. '
          'Responsive.value도 when도 mobile · tablet · desktop 세 개만 받았습니다. '
          '패키지가 스스로 차별점이라고 내세운 것을 정작 자기 DSL로는 쓸 수 없는 '
          '상태였습니다. 2.0은 그 격차를 메우려고 만들었습니다.',
      en:
          'Look through the 1.x source and you find ScreenSize.expanded and '
          'extraLarge only where the classifier produces them, never where '
          'anything consumes them. Responsive.value and Responsive.when both '
          'took mobile, tablet and desktop and nothing else. The package could '
          'not express, through its own DSL, the thing it advertised as its '
          'differentiator. 2.0 was written to close that gap.',
      ja:
          '1.x のソースを見ると、ScreenSize.expanded と extraLarge は分類器が値を'
          '作る場所にしかなく、その値を使う場所はどこにもありませんでした。'
          'Responsive.value も when も mobile・tablet・desktop の三つしか'
          '受け取りません。パッケージが売りにしていたものを、自分の DSL では'
          '表現できない状態だったわけです。2.0 はその差を埋めるために作りました。',
      zh:
          '翻一遍 1.x 的源码就会发现，ScreenSize.expanded 和 extraLarge 只出现在'
          '分类器产生它们的地方，没有任何地方真正消费它们。Responsive.value 和 '
          'when 都只接收 mobile、tablet、desktop 三个参数。这个包把自己标榜为卖点'
          '的东西，却无法用自己的 DSL 表达出来。2.0 就是为了补上这段差距而写的。',
      es:
          'Si recorres el código de 1.x, verás que ScreenSize.expanded y '
          'extraLarge solo aparecen donde el clasificador los produce, nunca '
          'donde algo los consume. Responsive.value y Responsive.when recibían '
          'mobile, tablet y desktop, y nada más. El paquete no podía expresar, '
          'con su propio DSL, aquello que anunciaba como su diferencial. 2.0 se '
          'escribió para cerrar ese hueco.',
      fr:
          'En parcourant le code de 1.x, on trouve ScreenSize.expanded et '
          'extraLarge uniquement là où le classificateur les produit, jamais là '
          'où quelque chose les consomme. Responsive.value et Responsive.when ne '
          'prenaient que mobile, tablet et desktop. Le paquet ne pouvait pas '
          'exprimer, avec son propre DSL, ce qu\'il mettait en avant comme '
          'atout. 2.0 a été écrit pour combler cet écart.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '1.x 소스에서 확인한 것',
      en: 'What the 1.x source showed',
      ja: '1.x のソースで確認したこと',
      zh: '在 1.x 源码里看到的',
      es: 'Lo que mostraba el código de 1.x',
      fr: 'Ce que montrait le code de 1.x',
    ),
  ),
  const DocSubheading(
    L(
      ko: '이 페이지에 대하여',
      en: 'About this page',
      ja: 'このページについて',
      zh: '关于本页',
      es: 'Sobre esta página',
      fr: 'À propos de cette page',
    ),
  ),
  const DocText(
    L(
      ko:
          '이 문서는 Flutter 앱을 웹으로 빌드한 것이고, flutter_dsl을 의존성으로 '
          '씁니다. 왼쪽 내비게이션이 남아 있을지 접힐지, 아래 데모들이 어떻게 '
          '반응할지, 코드와 결과가 나란히 놓일지 위아래로 쌓일지를 전부 이 '
          '패키지가 정합니다. 창 너비를 바꿔 보세요. 여기서 일어나는 일이 곧 '
          '패키지의 동작입니다.',
      en:
          'This site is a Flutter app compiled for the web, and it depends on '
          'flutter_dsl. Whether the sidebar stays or folds away, how every demo '
          'below reacts, whether code sits beside its result or above it: the '
          'package decides all of it. Resize the window and watch. What happens '
          'here is what the package does.',
      ja:
          'このサイトは Flutter アプリを Web 向けにビルドしたもので、flutter_dsl '
          'に依存しています。左のナビゲーションが残るかたたまれるか、下のデモが'
          'どう反応するか、コードと結果が横並びになるか縦に積まれるか。すべて'
          'このパッケージが決めています。ウィンドウ幅を変えてみてください。'
          'ここで起きることが、そのままパッケージの動作です。',
      zh:
          '这个站点是一个编译到 Web 的 Flutter 应用，依赖 flutter_dsl。侧栏是留下'
          '还是收起、下面每个示例如何响应、代码与结果是并排还是上下叠放，全都由'
          '这个包决定。拖动窗口宽度看看：这里发生的事，就是这个包的行为。',
      es:
          'Este sitio es una app de Flutter compilada para web, y depende de '
          'flutter_dsl. Si la barra lateral se queda o se pliega, cómo reacciona '
          'cada demo de abajo, si el código va al lado del resultado o encima: lo '
          'decide todo el paquete. Cambia el ancho de la ventana y míralo: lo que '
          'pasa aquí es lo que hace el paquete.',
      fr:
          'Ce site est une application Flutter compilée pour le web, et elle '
          'dépend de flutter_dsl. Que la barre latérale reste ou se replie, '
          'comment chaque démo ci-dessous réagit, si le code se place à côté de '
          'son résultat ou au-dessus : tout cela, c\'est le paquet qui le décide. '
          'Redimensionnez la fenêtre : ce qui se passe ici, c\'est ce que fait le '
          'paquet.',
    ),
  ),
  _windowClassReadout(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

/// 세 가지 읽기를 한 자리에서 보여주는 라이브 리드아웃.
Widget _windowClassReadout(BuildContext context) => LiveDemo(
  code: const L.same(
    'final size  = context.windowSize;   // the class\n'
    'final width = context.windowWidth;  // the raw width\n'
    'final bp    = ResponsiveModel.breakpointsOf(context);',
  ),
  caption: const L(
    ko: '창을 좁히거나 넓혀 보세요. 세 값이 서로 다른 빈도로 바뀝니다.',
    en:
        'Narrow or widen the window. The three values change at three '
        'different rates.',
    ja:
        'ウィンドウを狭めたり広げたりしてみてください。三つの値はそれぞれ違う'
        '頻度で変わります。',
    zh: '把窗口拉窄或拉宽。这三个值的变化频率各不相同。',
    es:
        'Estrecha o ensancha la ventana: los tres valores cambian a ritmos '
        'distintos.',
    fr:
        'Rétrécissez ou élargissez la fenêtre : les trois valeurs changent à '
        'des rythmes différents.',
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
    L(
      ko: '설치와 설정',
      en: 'Install & set up',
      ja: 'インストールと設定',
      zh: '安装与配置',
      es: 'Instalación y configuración',
      fr: 'Installation et configuration',
    ),
    subtitle: L(
      ko: '의존성을 추가하고, 앱 루트를 ResponsiveScope로 감싸면 됩니다.',
      en:
          'Add the dependency, then wrap the root of your app in a '
          'ResponsiveScope.',
      ja: '依存関係を追加し、アプリのルートを ResponsiveScope で包みます。',
      zh: '加上依赖，再把应用根部用 ResponsiveScope 包起来。',
      es:
          'Añade la dependencia y envuelve la raíz de tu app en un '
          'ResponsiveScope.',
      fr:
          'Ajoutez la dépendance, puis enveloppez la racine de l\'application '
          'dans un ResponsiveScope.',
    ),
  ),
  const CodeBlock(L.same('dependencies:\n  flutter_dsl: ^2.0.0')),
  const DocText(
    L(
      ko:
          '앱 루트를 ResponsiveScope로 한 번 감싸세요. 임계값을 여기 한 곳에서 '
          '정하고, 읽기 비용이 낮아지는 것도 이 스코프 덕분입니다. 스코프가 없어도 '
          '헬퍼는 동작하지만, 그때는 raw 너비에 의존하게 되어 매 프레임 '
          '리빌드됩니다.',
      en:
          'Wrap your app once in a ResponsiveScope. Thresholds are configured '
          'here and nowhere else, and this is also what keeps reads cheap. The '
          'helpers still work without a scope, but then they depend on the raw '
          'width and rebuild on every frame.',
      ja:
          'アプリのルートを ResponsiveScope で一度だけ包みます。しきい値はここ'
          '一か所で決め、読み取りのコストが下がるのもこのスコープのおかげです。'
          'スコープがなくてもヘルパーは動きますが、その場合は生の幅に依存し、'
          '毎フレーム再ビルドされます。',
      zh:
          '把应用根部用 ResponsiveScope 包一次。阈值只在这里配置，读取开销低也'
          '靠它。没有 scope 时辅助方法照样能用，但会依赖原始宽度，于是每一帧都'
          '重建。',
      es:
          'Envuelve la app una vez en un ResponsiveScope. Los umbrales se '
          'configuran aquí y en ningún otro sitio, y es también lo que mantiene '
          'baratas las lecturas. Sin scope los helpers siguen funcionando, pero '
          'pasan a depender del ancho en bruto y se reconstruyen en cada '
          'fotograma.',
      fr:
          'Enveloppez l\'application une fois dans un ResponsiveScope. Les seuils '
          'se configurent là et nulle part ailleurs, et c\'est aussi ce qui garde '
          'les lectures peu coûteuses. Sans scope les helpers fonctionnent '
          'toujours, mais ils dépendent alors de la largeur brute et se '
          'reconstruisent à chaque frame.',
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
      ko:
          '2.0에서 임계값은 List<double>입니다. 인라인으로 적은 '
          'const [600, 840, 1200, 1600]은 그대로 컴파일됩니다. double 자리에 놓인 '
          '정수 리터럴이 변환되기 때문입니다. 막히는 건 리스트가 자기 타입을 들고 '
          '올 때입니다. 다른 곳에 const bp = [600, 840, 1200, 1600]으로 선언하면 '
          'List<int>로 추론되고, const <int>[…]도 마찬가지입니다. '
          'const [600.0, 840.0, 1200.0, 1600.0]으로 쓰면 이 문제를 아예 피합니다. '
          '값은 네 개여야 하고, 엄격히 증가하면서 유한하고 음수가 아니어야 합니다. '
          '디버그 빌드에서 assert가 확인해 줍니다.',
      en:
          'Breakpoints are List<double> in 2.0. Written inline, '
          'const [600, 840, 1200, 1600] still compiles: the int literals convert '
          'in a double context. What breaks is a list that already carries its '
          'own type — a const bp = [600, 840, 1200, 1600] declared elsewhere '
          'infers List<int>, and so does const <int>[…]. Writing '
          'const [600.0, 840.0, 1200.0, 1600.0] avoids the question. Four '
          'values, strictly ascending, finite and non-negative; an assert checks '
          'that in debug builds.',
      ja:
          '2.0 でしきい値は List<double> です。インラインで書いた '
          'const [600, 840, 1200, 1600] はそのままコンパイルできます。double の'
          '文脈に置かれた整数リテラルが変換されるためです。困るのはリストが'
          '自分の型を持っている場合で、別の場所で const bp = [600, 840, 1200, '
          '1600] と宣言すると List<int> と推論され、const <int>[…] も同様です。'
          'const [600.0, 840.0, 1200.0, 1600.0] と書けばこの問題は起きません。'
          '値は四つ、厳密に増加し、有限かつ非負である必要があります。'
          'デバッグビルドでは assert が確認します。',
      zh:
          '2.0 里阈值是 List<double>。直接写在参数里的 '
          'const [600, 840, 1200, 1600] 照样能编译，因为整数字面量会在 double '
          '上下文里转换。出问题的是列表自带类型的情况：在别处写 '
          'const bp = [600, 840, 1200, 1600] 会被推断成 List<int>，'
          'const <int>[…] 也一样。写成 const [600.0, 840.0, 1200.0, 1600.0] '
          '就不用纠结。必须是四个值，严格递增、有限且非负；调试构建里有 assert '
          '会检查。',
      es:
          'En 2.0 los breakpoints son List<double>. Escrito en línea, '
          'const [600, 840, 1200, 1600] sigue compilando: los literales enteros '
          'se convierten en un contexto double. Lo que falla es una lista que ya '
          'lleva su propio tipo: un const bp = [600, 840, 1200, 1600] declarado '
          'en otro sitio se infiere como List<int>, igual que const <int>[…]. '
          'Escribir const [600.0, 840.0, 1200.0, 1600.0] evita la duda. Cuatro '
          'valores, estrictamente crecientes, finitos y no negativos; un assert '
          'lo comprueba en compilaciones de depuración.',
      fr:
          'En 2.0 les seuils sont des List<double>. Écrit en ligne, '
          'const [600, 840, 1200, 1600] compile toujours : les littéraux entiers '
          'se convertissent dans un contexte double. Ce qui casse, c\'est une '
          'liste qui porte déjà son type — un const bp = [600, 840, 1200, 1600] '
          'déclaré ailleurs est inféré List<int>, tout comme const <int>[…]. '
          'Écrire const [600.0, 840.0, 1200.0, 1600.0] évite la question. Quatre '
          'valeurs, strictement croissantes, finies et positives ou nulles ; un '
          'assert le vérifie en build de debug.',
    ),
    tone: CalloutTone.warning,
    title: L(
      ko: '임계값 타입이 바뀌었습니다',
      en: 'The threshold type changed',
      ja: 'しきい値の型が変わりました',
      zh: '阈值类型变了',
      es: 'El tipo de los umbrales cambió',
      fr: 'Le type des seuils a changé',
    ),
  ),
  const DocSubheading(
    L(
      ko: '베이스 클래스로 분기하기',
      en: 'Branching with the base class',
      ja: 'ベースクラスで分岐する',
      zh: '用基类做分支',
      es: 'Bifurcar con la clase base',
      fr: 'Brancher avec la classe de base',
    ),
  ),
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
      '          expanded: () => const DualPane(),\n'
      '          large: () => const ThreePane(),\n'
      '        ),\n'
      '      );\n'
      '}',
    ),
  ),
  const DocText(
    L(
      ko:
          '상태가 있는 화면은 같은 일을 둘로 나눕니다. ResponsiveStatefulWidget 에는 '
          '생성자와 createState 만 있고, buildResponsive 는 State<T> 대신 '
          'ResponsiveState<T> 를 상속한 state 쪽에 둡니다. 두 짝이 함께여야 '
          '클래스가 전달됩니다.',
      en:
          'A screen that keeps state splits the same job in two. '
          'ResponsiveStatefulWidget carries the constructor and createState; '
          'buildResponsive lives on the state, which extends '
          'ResponsiveState<T> instead of State<T>. The class arrives once both '
          'halves are in place.',
      ja:
          '状態を持つ画面は同じ役割を二つに分けます。ResponsiveStatefulWidget には'
          'コンストラクタと createState だけがあり、buildResponsive は State<T> '
          'ではなく ResponsiveState<T> を継承した state 側に置きます。二つが'
          'そろって初めてクラスが渡ります。',
      zh:
          '有状态的页面把同一件事分成两半。ResponsiveStatefulWidget 只有构造函数和 '
          'createState，buildResponsive 放在继承 ResponsiveState<T>（而不是 '
          'State<T>）的 state 上。两半都到位，类别才会传进来。',
      es:
          'Una pantalla con estado reparte el mismo trabajo en dos. '
          'ResponsiveStatefulWidget lleva el constructor y createState; '
          'buildResponsive vive en el state, que extiende ResponsiveState<T> en '
          'lugar de State<T>. La clase llega cuando están las dos mitades.',
      fr:
          'Un écran avec état répartit le même travail en deux. '
          'ResponsiveStatefulWidget porte le constructeur et createState ; '
          'buildResponsive vit sur le state, qui étend ResponsiveState<T> au '
          'lieu de State<T>. La classe arrive une fois les deux moitiés en '
          'place.',
    ),
  ),
  const CodeBlock(
    L.same(
      'class SalesChart extends ResponsiveStatefulWidget {\n'
      '  const SalesChart({super.key});\n'
      '\n'
      '  @override\n'
      '  State<SalesChart> createState() => _SalesChartState();\n'
      '}\n'
      '\n'
      'class _SalesChartState extends ResponsiveState<SalesChart> {\n'
      '  Range _range = Range.month;\n'
      '\n'
      '  @override\n'
      '  Widget buildResponsive(BuildContext context, WindowSize size) =>\n'
      '      size.atLeast(WindowSize.expanded)\n'
      '          ? _WithLegend(range: _range, onChange: _select)\n'
      '          : _Bare(range: _range, onChange: _select);\n'
      '\n'
      '  void _select(Range range) => setState(() => _range = range);\n'
      '}',
    ),
  ),
  const DocText(
    L(
      ko:
          '반응형 위젯과 @ResponsiveView에는 breakpoints 파라미터가 없습니다. '
          '1.x에는 있었고, 2.0에서 뺐습니다. 같은 임계값을 두 군데서 정할 수 '
          '있으면 화면마다 기준이 달라지고, 레이아웃이 서로 어긋납니다. 창 '
          '임계값을 바꾸는 곳은 스코프 하나뿐입니다. ConstraintScope만 자기 '
          'breakpoints를 받는데, 그건 창이 아니라 슬롯 폭을 분류하기 때문입니다.',
      en:
          'The responsive widgets and @ResponsiveView have no breakpoints '
          'parameter. 1.x had one; 2.0 dropped it. If the same thresholds can be '
          'set in two places, different screens end up using different ones and '
          'the layouts stop agreeing. The scope is the only place window '
          'thresholds change. ConstraintScope does take its own breakpoints, '
          'because it classifies a slot width rather than the window.',
      ja:
          'レスポンシブ系ウィジェットと @ResponsiveView に breakpoints '
          'パラメータはありません。1.x にはありましたが、2.0 で外しました。'
          '同じしきい値を二か所で決められると画面ごとに基準がずれ、レイアウトが'
          '食い違います。ウィンドウのしきい値を変える場所はスコープ一つだけです。'
          'ConstraintScope だけは自分の breakpoints を受け取りますが、これは'
          'ウィンドウではなくスロット幅を分類するためです。',
      zh:
          '响应式组件和 @ResponsiveView 都没有 breakpoints 参数。1.x 有，2.0 '
          '去掉了。同一组阈值要是能在两个地方设置，不同页面就会用上不同的标准，'
          '布局随之对不上。改窗口阈值的地方只有 scope 一处。只有 ConstraintScope '
          '接收自己的 breakpoints，因为它分类的是插槽宽度，而不是窗口。',
      es:
          'Los widgets adaptables y @ResponsiveView no tienen parámetro '
          'breakpoints. 1.x lo tenía; 2.0 lo quitó. Si los mismos umbrales se '
          'pueden definir en dos sitios, cada pantalla acaba usando unos '
          'distintos y los layouts dejan de coincidir. El scope es el único '
          'sitio donde cambian los umbrales de ventana. ConstraintScope sí '
          'recibe los suyos, porque clasifica el ancho de un hueco y no el de la '
          'ventana.',
      fr:
          'Les widgets adaptatifs et @ResponsiveView n\'ont pas de paramètre '
          'breakpoints. 1.x en avait un ; 2.0 l\'a retiré. Si les mêmes seuils '
          'peuvent être définis à deux endroits, chaque écran finit par utiliser '
          'les siens et les mises en page ne concordent plus. Le scope est le '
          'seul endroit où changent les seuils de fenêtre. ConstraintScope '
          'accepte les siens, parce qu\'il classe une largeur d\'emplacement et '
          'non la fenêtre.',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

// -------------------------------------------------------------- windowsize

Widget _windowSize(BuildContext context) => [
  const DocHeading(
    L.same('WindowSize'),
    subtitle: L(
      ko: '창 크기 클래스 다섯 가지와, 범위를 비교하는 atLeast · atMost.',
      en:
          'The five window size classes, plus atLeast and atMost for comparing '
          'ranges.',
      ja: '五つのウィンドウサイズクラスと、範囲を比べる atLeast・atMost。',
      zh: '五个窗口尺寸类别，以及用来比较范围的 atLeast 和 atMost。',
      es:
          'Las cinco clases de tamaño de ventana, más atLeast y atMost para '
          'comparar rangos.',
      fr:
          'Les cinq classes de taille de fenêtre, plus atLeast et atMost pour '
          'comparer des plages.',
    ),
  ),
  const DocTable(
    headers: [
      L(ko: '클래스', en: 'Class', ja: 'クラス', zh: '类别', es: 'Clase', fr: 'Classe'),
      L(
        ko: '기본 범위',
        en: 'Default range',
        ja: '既定の範囲',
        zh: '默认范围',
        es: 'Rango por defecto',
        fr: 'Plage par défaut',
      ),
      L(
        ko: '흔한 상황',
        en: 'Typical situation',
        ja: '典型的な場面',
        zh: '常见场景',
        es: 'Situación típica',
        fr: 'Situation typique',
      ),
    ],
    rows: [
      [
        L.same('`compact`'),
        L.same('< 600dp'),
        L(
          ko: '세로로 든 휴대폰, 좁은 창',
          en: 'Phone in portrait, narrow window',
          ja: '縦持ちのスマートフォン、狭いウィンドウ',
          zh: '竖屏手机、窄窗口',
          es: 'Móvil en vertical, ventana estrecha',
          fr: 'Téléphone en portrait, fenêtre étroite',
        ),
      ],
      [
        L.same('`medium`'),
        L.same('600 – 839dp'),
        L(
          ko: '가로로 든 휴대폰, 작은 태블릿, 화면을 반으로 나눈 창',
          en: 'Phone in landscape, small tablet, half-screen window',
          ja: '横持ちのスマートフォン、小型タブレット、画面半分のウィンドウ',
          zh: '横屏手机、小平板、半屏窗口',
          es: 'Móvil en horizontal, tablet pequeña, ventana a media pantalla',
          fr: 'Téléphone en paysage, petite tablette, fenêtre en demi-écran',
        ),
      ],
      [
        L.same('`expanded`'),
        L.same('840 – 1199dp'),
        L(
          ko: '태블릿, 펼친 폴더블',
          en: 'Tablet, unfolded foldable',
          ja: 'タブレット、開いた折りたたみ端末',
          zh: '平板、展开的折叠屏',
          es: 'Tablet, plegable desplegado',
          fr: 'Tablette, pliable déplié',
        ),
      ],
      [
        L.same('`large`'),
        L.same('1200 – 1599dp'),
        L(
          ko: '데스크톱 창',
          en: 'Desktop window',
          ja: 'デスクトップのウィンドウ',
          zh: '桌面窗口',
          es: 'Ventana de escritorio',
          fr: 'Fenêtre de bureau',
        ),
      ],
      [
        L.same('`extraLarge`'),
        L.same('≥ 1600dp'),
        L(
          ko: '큰 데스크톱 창, 외부 모니터',
          en: 'Large desktop window, external monitor',
          ja: '大きなデスクトップウィンドウ、外部モニター',
          zh: '大号桌面窗口、外接显示器',
          es: 'Ventana de escritorio grande, monitor externo',
          fr: 'Grande fenêtre de bureau, écran externe',
        ),
      ],
    ],
  ),
  const DocText(
    L(
      ko:
          '위 dp 범위는 기본값(WindowSizeBreakpoints.material3)입니다. 임계값을 '
          '직접 주면 경계는 옮겨가지만 순서는 그대로이고, atLeast와 atMost의 '
          '의미도 달라지지 않습니다.',
      en:
          'Those dp ranges are the defaults, from '
          'WindowSizeBreakpoints.material3. Pass your own thresholds and the '
          'boundaries move, but the ordering stays, and so does what atLeast '
          'and atMost mean.',
      ja:
          'この dp の範囲は既定値（WindowSizeBreakpoints.material3）です。'
          '自分でしきい値を渡せば境界は動きますが、順序は変わらず、atLeast と '
          'atMost の意味も変わりません。',
      zh:
          '上面的 dp 范围是默认值，来自 WindowSizeBreakpoints.material3。传入'
          '自定义阈值后边界会移动，但顺序不变，atLeast 和 atMost 的含义也不变。',
      es:
          'Esos rangos en dp son los valores por defecto, de '
          'WindowSizeBreakpoints.material3. Si pasas tus propios umbrales, los '
          'límites se mueven, pero el orden se mantiene, igual que el '
          'significado de atLeast y atMost.',
      fr:
          'Ces plages en dp sont les valeurs par défaut, issues de '
          'WindowSizeBreakpoints.material3. Si vous passez vos propres seuils, '
          'les bornes bougent, mais l\'ordre reste, tout comme le sens '
          'd\'atLeast et d\'atMost.',
    ),
  ),
  _rangeDemo(context),
  const DocSubheading(
    L(
      ko: '기기 이름이 없는 이유',
      en: 'Why there are no device names',
      ja: '端末名がない理由',
      zh: '为什么没有设备名称',
      es: 'Por qué no hay nombres de dispositivo',
      fr: 'Pourquoi il n\'y a pas de noms d\'appareils',
    ),
  ),
  const DocText(
    L(
      ko:
          'isMobile, isTablet, isDesktop은 일부러 넣지 않았습니다. 그 이름들이 '
          '공식 가이드가 하지 말라는 바로 그 분기를 부르기 때문입니다. 범위가 '
          '필요하면 atLeast와 atMost로 직접 쓰세요. 그러면 어떤 범위인지가 호출 '
          '지점에 그대로 보입니다.',
      en:
          'isMobile, isTablet and isDesktop are deliberately missing. Those '
          'names invite exactly the branch the official guidance warns about. '
          'When you need a range, spell it out with atLeast and atMost, and '
          'the range stays visible right where you use it.',
      ja:
          'isMobile・isTablet・isDesktop は意図的に用意していません。これらの'
          '名前は、公式ガイドが避けるよう求めている分岐をそのまま誘うからです。'
          '範囲が必要なら atLeast と atMost で書いてください。どういう範囲なのかが'
          '呼び出し側にそのまま残ります。',
      zh:
          'isMobile、isTablet、isDesktop 是故意不提供的。这些名字正好会诱导出'
          '官方指南警告的那种分支。需要范围时就用 atLeast 和 atMost 写出来，'
          '范围会直接留在调用处。',
      es:
          'isMobile, isTablet e isDesktop faltan a propósito: esos nombres '
          'invitan justo a la bifurcación contra la que avisa la guía '
          'oficial. Cuando necesites un rango, escríbelo con atLeast y '
          'atMost; así el rango queda a la vista donde lo usas.',
      fr:
          'isMobile, isTablet et isDesktop manquent volontairement : ces noms '
          'appellent exactement le branchement contre lequel le guide '
          'officiel met en garde. Quand vous avez besoin d\'une plage, '
          'écrivez-la avec atLeast et atMost ; elle reste alors visible là où '
          'vous l\'utilisez.',
    ),
  ),
  const CodeBlock(
    L(
      ko:
          '// 1.x의 size.isTablet과 정확히 같은 범위\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      en:
          '// Exactly the range 1.x size.isTablet covered\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      ja:
          '// 1.x の size.isTablet とまったく同じ範囲\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      zh:
          '// 与 1.x 的 size.isTablet 覆盖范围完全一致\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      es:
          '// Exactamente el rango que cubría size.isTablet en 1.x\n'
          'size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)',
      fr:
          '// Exactement la plage que couvrait size.isTablet en 1.x\n'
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
    ko: '지금 이 창에 대해 두 비교를 실제로 평가한 결과입니다.',
    en: 'The predicates, evaluated against your window as it is right now.',
    ja: '今のこのウィンドウに対して、二つの比較を実際に評価した結果です。',
    zh: '这是针对你当前窗口实际求值的结果。',
    es: 'Los predicados, evaluados contra tu ventana tal y como está ahora.',
    fr:
        'Les prédicats, évalués sur votre fenêtre telle qu\'elle est en ce '
        'moment.',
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
      ko: '창 크기에 따라 값을 고르는 세 가지 방법: value, widget, bucket.',
      en:
          'Three ways to pick a value from the window size: value, widget and '
          'bucket.',
      ja: 'ウィンドウサイズに応じて値を選ぶ三つの方法: value・widget・bucket。',
      zh: '按窗口尺寸挑选取值的三种方式：value、widget、bucket。',
      es:
          'Tres formas de elegir un valor según el tamaño de la ventana: value, '
          'widget y bucket.',
      fr:
          'Trois façons de choisir une valeur selon la taille de la fenêtre : '
          'value, widget et bucket.',
    ),
  ),
  const DocTable(
    headers: [
      L.same('API'),
      L(
        ko: '평가 시점',
        en: 'Evaluation',
        ja: '評価',
        zh: '求值',
        es: 'Evaluación',
        fr: 'Évaluation',
      ),
      L(
        ko: '빠뜨린 클래스',
        en: 'Classes you leave out',
        ja: '省いたクラス',
        zh: '省略的类别',
        es: 'Clases que omites',
        fr: 'Classes omises',
      ),
    ],
    rows: [
      [
        L.same('`Responsive.value<T>`'),
        L(
          ko: '즉시',
          en: 'Eager',
          ja: '即時',
          zh: '立即',
          es: 'Inmediata',
          fr: 'Immédiate',
        ),
        L(
          ko: '한 단계씩 아래로 내려가며 채웁니다. 위젯 노드는 늘지 않습니다.',
          en: 'Cascades down one class at a time. Adds no widget nodes.',
          ja: '一段ずつ下へたどって埋めます。ウィジェットノードは増えません。',
          zh: '逐级向下回退填充。不增加 widget 节点。',
          es: 'Cae una clase a la vez. No añade nodos de widget.',
          fr: 'Redescend d\'une classe à la fois. N\'ajoute aucun nœud.',
        ),
      ],
      [
        L.same('`Responsive.widget`'),
        L(
          ko: '지연 (빌더)',
          en: 'Lazy (builders)',
          ja: '遅延（ビルダー）',
          zh: '惰性（builder）',
          es: 'Perezosa (builders)',
          fr: 'Paresseuse (builders)',
        ),
        L(
          ko: '같은 방식으로 채웁니다. 고른 분기만 만듭니다.',
          en: 'Same cascade. Only the chosen branch is built.',
          ja: '同じようにたどります。選ばれた枝だけを作ります。',
          zh: '同样的回退。只构建被选中的那一支。',
          es: 'La misma cascada. Solo se construye la rama elegida.',
          fr: 'La même cascade. Seule la branche retenue est construite.',
        ),
      ],
      [
        L.same('`Responsive.bucket<T>`'),
        L(
          ko: '지연 (빌더)',
          en: 'Lazy (builders)',
          ja: '遅延（ビルダー）',
          zh: '惰性（builder）',
          es: 'Perezosa (builders)',
          fr: 'Paresseuse (builders)',
        ),
        L(
          ko: '다섯 개 모두 필수라, 빠뜨릴 수 없습니다.',
          en: 'All five are required, so you can\'t leave any out.',
          ja: '五つすべて必須で、省くことはできません。',
          zh: '五个全部必填，不能省略。',
          es: 'Las cinco son obligatorias, así que no puedes omitir ninguna.',
          fr: 'Les cinq sont obligatoires : impossible d\'en omettre une.',
        ),
      ],
    ],
  ),
  const DocText(
    L(
      ko:
          'value가 즉시 평가인 이유는 간단합니다. double이나 Color를 thunk로 '
          '감싸면 아끼는 건 없고 클로저만 하나 더 생깁니다. 분기가 위젯일 때만 '
          'widget을 쓰세요. 1.x의 Responsive.when은 매 프레임 모든 분기를 만든 '
          '다음 하나만 쓰고 나머지를 버렸습니다.',
      en:
          'value is eager for a simple reason: wrapping a double or a Color in a '
          'thunk allocates a closure and saves nothing. Reach for widget when '
          'the branches are widgets. 1.x\'s Responsive.when built every branch '
          'on every frame and threw all but one away.',
      ja:
          'value が即時評価なのは単純な理由からです。double や Color を thunk で'
          '包んでも、節約できるものはなくクロージャが一つ増えるだけです。分岐が'
          'ウィジェットのときだけ widget を使ってください。1.x の '
          'Responsive.when は毎フレームすべての分岐を作り、一つを残して捨てて'
          'いました。',
      zh:
          'value 之所以立即求值，原因很简单：把 double 或 Color 包进 thunk 什么也'
          '省不下来，只会多分配一个闭包。只有当分支是 widget 时才用 widget。'
          '1.x 的 Responsive.when 每帧都构建所有分支，然后只留一个、丢掉其余。',
      es:
          'value es inmediata por una razón sencilla: envolver un double o un '
          'Color en un thunk asigna un closure y no ahorra nada. Usa widget '
          'cuando las ramas sean widgets. El Responsive.when de 1.x construía '
          'todas las ramas en cada fotograma y tiraba todas menos una.',
      fr:
          'value est immédiate pour une raison simple : envelopper un double ou '
          'une Color dans un thunk alloue une closure et n\'économise rien. '
          'Prenez widget quand les branches sont des widgets. Le Responsive.when '
          'de 1.x construisait toutes les branches à chaque frame et jetait tout '
          'sauf une.',
    ),
  ),
  _cascadeDemo(context),
  const DocSubheading(
    L(
      ko: 'Responsive.widget — 고른 분기만 만듭니다',
      en: 'Responsive.widget — only one branch gets built',
      ja: 'Responsive.widget — 選ばれた枝だけを作る',
      zh: 'Responsive.widget — 只构建一个分支',
      es: 'Responsive.widget: solo se construye una rama',
      fr: 'Responsive.widget : une seule branche est construite',
    ),
  ),
  _widgetDemo(context),
  const DocSubheading(
    L(
      ko: 'Responsive.bucket — 다섯 개 모두 필수',
      en: 'Responsive.bucket — all five required',
      ja: 'Responsive.bucket — 五つすべて必須',
      zh: 'Responsive.bucket — 五个都必填',
      es: 'Responsive.bucket: las cinco son obligatorias',
      fr: 'Responsive.bucket : les cinq sont obligatoires',
    ),
  ),
  _bucketDemo(context),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _cascadeDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded는 medium에서, extraLarge는 large에서 채워집니다',
    en:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded falls back to medium, extraLarge to large',
    ja:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded は medium、extraLarge は large から埋まります',
    zh:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded 回退到 medium，extraLarge 回退到 large',
    es:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded cae a medium; extraLarge, a large',
    fr:
        'Responsive.value<double>(\n'
        '  context,\n'
        '  compact: 8,\n'
        '  medium: 16,\n'
        '  large: 32,\n'
        ')  // expanded retombe sur medium, extraLarge sur large',
  ),
  caption: const L(
    ko: 'expanded와 extraLarge는 적지 않았는데도 값이 나옵니다. 이게 캐스케이드입니다.',
    en:
        'expanded and extraLarge were never supplied and still resolve. '
        'That\'s the cascade.',
    ja:
        'expanded と extraLarge は渡していないのに値が出ます。これがカスケード'
        'です。',
    zh: 'expanded 和 extraLarge 根本没传，却照样有值。这就是回退。',
    es:
        'expanded y extraLarge no se pasaron y aun así resuelven. Eso es la '
        'cascada.',
    fr:
        'expanded et extraLarge n\'ont jamais été fournis et se résolvent '
        'quand même. C\'est la cascade.',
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
    ko: '나머지 네 분기는 만들어지지도 않습니다. 빌더를 받기 때문입니다.',
    en:
        'The other four branches are never constructed, because this takes '
        'builders.',
    ja: '残り四つの分岐は作られもしません。ビルダーを受け取るからです。',
    zh: '另外四个分支压根不会被构建，因为这里接收的是 builder。',
    es:
        'Las otras cuatro ramas ni siquiera se construyen, porque esto recibe '
        'builders.',
    fr:
        'Les quatre autres branches ne sont même pas construites, car la '
        'méthode reçoit des builders.',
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
    ko:
        '다섯 중 하나라도 빠지면 컴파일되지 않습니다. context.windowSize로 '
        'switch를 써도 똑같이 모든 경우를 다룹니다.',
    en:
        'Leave any of the five out and it will not compile. A switch on '
        'context.windowSize covers every case just as well.',
    ja:
        '五つのうち一つでも欠けるとコンパイルできません。context.windowSize に'
        '対する switch も同じくすべての場合を網羅します。',
    zh:
        '五个里少一个就编译不过。对 context.windowSize 做 switch 同样覆盖所有'
        '情况。',
    es:
        'Si omites cualquiera de las cinco, no compila. Un switch sobre '
        'context.windowSize cubre todos los casos igual de bien.',
    fr:
        'Omettez l\'une des cinq et ça ne compile pas. Un switch sur '
        'context.windowSize couvre tous les cas tout aussi bien.',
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
    L(
      ko: '보이기와 변환',
      en: 'Visibility & transforms',
      ja: '表示と変換',
      zh: '显隐与变换',
      es: 'Visibilidad y transformaciones',
      fr: 'Visibilité et transformations',
    ),
    subtitle: L(
      ko:
          '창 크기에 따라 위젯을 숨기거나 변환하는 확장 다섯 개. BuildContext는 '
          '넘기지 않아도 됩니다.',
      en:
          'Five extensions that hide or transform a widget according to the '
          'window size. None of them needs a BuildContext.',
      ja:
          'ウィンドウサイズに応じてウィジェットを隠したり変換したりする五つの'
          '拡張。BuildContext を渡す必要はありません。',
      zh: '根据窗口尺寸隐藏或变换 widget 的五个扩展，都不用你传 BuildContext。',
      es:
          'Cinco extensiones que ocultan o transforman un widget según el tamaño '
          'de la ventana. Ninguna necesita un BuildContext.',
      fr:
          'Cinq extensions qui masquent ou transforment un widget selon la '
          'taille de la fenêtre. Aucune n\'a besoin d\'un BuildContext.',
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
      ko:
          '각 확장은 Builder를 하나씩 끼워 넣습니다. BuildContext를 받지 않아도 '
          '되는 게 그 덕분입니다. 이 Builder는 클래스에만 의존하므로 클래스가 '
          '바뀔 때만 리빌드되고, 리사이즈하는 매 픽셀마다 리빌드되지는 않습니다.',
      en:
          'Each one slips in a single Builder, which is why you don\'t have '
          'to hand it a BuildContext. That Builder depends on the class '
          'alone, so it rebuilds when the class changes and not on every '
          'pixel of a resize.',
      ja:
          'それぞれが Builder を一つ差し込みます。BuildContext を渡さずに済むのは'
          'そのためです。この Builder はクラスにだけ依存するので、クラスが変わった'
          'ときに再ビルドされ、リサイズの 1 ピクセルごとには再ビルドされません。',
      zh:
          '每个扩展都会插入一个 Builder，这正是你不用传 BuildContext 的原因。'
          '这个 Builder 只依赖类别，所以只在类别变化时重建，而不是拖动时每一'
          '像素都重建。',
      es:
          'Cada una inserta un único Builder, y por eso no tienes que pasarle '
          'un BuildContext. Ese Builder depende solo de la clase, así que se '
          'reconstruye cuando la clase cambia y no en cada píxel de un '
          'redimensionado.',
      fr:
          'Chacune glisse un seul Builder, et c\'est pour ça que vous n\'avez '
          'pas à lui passer de BuildContext. Ce Builder ne dépend que de la '
          'classe : il se reconstruit quand la classe change, pas à chaque '
          'pixel d\'un redimensionnement.',
    ),
  ),
  _visibilityDemo(context),
  const DocSubheading(
    L(
      ko: '변환 — 양쪽 방향 모두',
      en: 'Transforms, in both directions',
      ja: '変換 — 両方向',
      zh: '变换 — 两个方向',
      es: 'Transformaciones en ambas direcciones',
      fr: 'Transformations, dans les deux sens',
    ),
  ),
  _transformDemo(context),
  const Callout(
    L(
      ko:
          'hiddenUpTo는 일부러 없습니다. visibleFrom과 visibleUpTo가 이미 양쪽 '
          '방향을 덮고, hiddenFrom은 medium 이상에서 visibleUpTo(한 단계 아래)를 '
          '짧게 쓴 것입니다. compact은 아래가 없어서 hiddenFrom(compact)만 '
          '예외인데, 그건 늘 숨기라는 뜻이라 쓸 일이 없습니다. 같은 범위를 네 '
          '번째 방식으로 또 적을 수 있게 하면 API만 커지고 할 수 있는 일은 '
          '그대로입니다. onAtMost는 반대였습니다. "이 클래스와 그 아래에서만 '
          '변환"을 한 번 호출로 쓸 방법이 아예 없어서 추가했습니다.',
      en:
          'There is deliberately no hiddenUpTo. visibleFrom and visibleUpTo '
          'already cover both directions, and from medium up hiddenFrom is '
          'shorthand for visibleUpTo(the class below). compact is the one '
          'exception, since nothing sits below it: hiddenFrom(compact) means '
          'always hidden, which nobody writes on purpose. A fourth way to write '
          'the same range grows the API without letting you do anything new. '
          'onAtMost was the opposite case: "transform at this class and '
          'narrower" had no one-call form at all, so it got added.',
      ja:
          'hiddenUpTo はあえて用意していません。visibleFrom と visibleUpTo で'
          '両方向をすでに覆えますし、medium 以上では hiddenFrom は '
          'visibleUpTo（一段下のクラス）の省略形です。compact だけは下がないので'
          '例外ですが、hiddenFrom(compact) は常に隠すという意味で、わざわざ書く'
          'ものではありません。同じ範囲を四つ目の書き方で書けるようにしても、'
          'API が太るだけでできることは増えません。onAtMost は逆でした。'
          '「このクラス以下だけ変換」を一回の呼び出しで書く方法がまったく'
          'なかったので追加しました。',
      zh:
          '故意没有 hiddenUpTo。visibleFrom 和 visibleUpTo 已经覆盖了两个方向，'
          '从 medium 往上，hiddenFrom 不过是 visibleUpTo（下一级类别）的简写。'
          'compact 是唯一的例外，因为它下面没有东西：hiddenFrom(compact) 意味着'
          '永远隐藏，没人会特意这么写。给同一个范围再加第四种写法，只会让 API '
          '变大，能做的事一点没多。onAtMost 则相反："在这个类别及更窄时变换"根本'
          '没有一次调用的写法，所以把它加了进来。',
      es:
          'No hay hiddenUpTo, y es a propósito. visibleFrom y visibleUpTo ya '
          'cubren ambas direcciones, y de medium hacia arriba hiddenFrom es la '
          'forma corta de visibleUpTo(la clase de abajo). compact es la única '
          'excepción, porque debajo no hay nada: hiddenFrom(compact) significa '
          'oculto siempre, que nadie escribe a propósito. Una cuarta manera de '
          'escribir el mismo rango engorda la API sin dejarte hacer nada nuevo. '
          'Con onAtMost pasaba lo contrario: "transforma en esta clase y más '
          'estrechas" no tenía ninguna forma de una sola llamada, así que se '
          'añadió.',
      fr:
          'Il n\'y a volontairement pas de hiddenUpTo. visibleFrom et '
          'visibleUpTo couvrent déjà les deux sens, et à partir de medium '
          'hiddenFrom n\'est qu\'un raccourci pour visibleUpTo(la classe du '
          'dessous). compact fait exception, puisque rien ne se trouve en '
          'dessous : hiddenFrom(compact) veut dire toujours masqué, ce que '
          'personne n\'écrit exprès. Une quatrième façon d\'écrire la même plage '
          'alourdit l\'API sans rien permettre de neuf. Pour onAtMost c\'était '
          'l\'inverse : « transformer à cette classe et plus étroit » n\'avait '
          'aucune forme en un appel, d\'où son ajout.',
    ),
    title: L(
      ko: 'hiddenUpTo가 없는 이유',
      en: 'Why there is no hiddenUpTo',
      ja: 'hiddenUpTo がない理由',
      zh: '为什么没有 hiddenUpTo',
      es: 'Por qué no existe hiddenUpTo',
      fr: 'Pourquoi hiddenUpTo n\'existe pas',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _visibilityDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        "'항상'.bodyMedium(context)\n"
        "'expanded부터'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'large부터 숨김'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'medium까지'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    en:
        "'always'.bodyMedium(context)\n"
        "'from expanded'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'hidden from large'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'up to medium'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    ja:
        "'常に'.bodyMedium(context)\n"
        "'expanded から'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'large から非表示'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'medium まで'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    zh:
        "'始终显示'.bodyMedium(context)\n"
        "'从 expanded 起'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'从 large 起隐藏'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'到 medium 为止'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    es:
        "'siempre'.bodyMedium(context)\n"
        "'desde expanded'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'oculto desde large'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'hasta medium'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
    fr:
        "'toujours'.bodyMedium(context)\n"
        "'à partir d\\'expanded'.bodyMedium(context)\n"
        '    .visibleFrom(WindowSize.expanded)\n'
        "'masqué dès large'.bodyMedium(context)\n"
        '    .hiddenFrom(WindowSize.large)\n'
        "'jusqu\\'à medium'.bodyMedium(context)\n"
        '    .visibleUpTo(WindowSize.medium)',
  ),
  caption: const L(
    ko:
        '창을 좁히고 넓히면 줄이 나타났다 사라집니다. 네 줄 중 몇 개가 보이는지 '
        '세어 보세요.',
    en:
        'Narrow and widen the window and the lines come and go. Count how '
        'many of the four you can see.',
    ja:
        'ウィンドウを狭めたり広げたりすると行が現れたり消えたりします。四行の'
        'うち何行見えるか数えてみてください。',
    zh: '把窗口拉窄再拉宽，这些行会出现和消失。数数四行里你能看到几行。',
    es:
        'Estrecha y ensancha la ventana y las líneas aparecen y desaparecen. '
        'Cuenta cuántas de las cuatro ves.',
    fr:
        'Rétrécissez puis élargissez la fenêtre : les lignes apparaissent et '
        'disparaissent. Comptez combien des quatre vous voyez.',
  ),
  child: Builder(
    builder: (c) => [
      const L(
        ko: '항상',
        en: 'always',
        ja: '常に',
        zh: '始终显示',
        es: 'siempre',
        fr: 'toujours',
      )(c).bodyMedium(c),
      const L(
            ko: 'expanded부터',
            en: 'from expanded',
            ja: 'expanded から',
            zh: '从 expanded 起',
            es: 'desde expanded',
            fr: 'à partir d\'expanded',
          )(c)
          .bodyMedium(c)
          .textColor(Colors.blue)
          .visibleFrom(WindowSize.expanded),
      const L(
        ko: 'large부터 숨김',
        en: 'hidden from large',
        ja: 'large から非表示',
        zh: '从 large 起隐藏',
        es: 'oculto desde large',
        fr: 'masqué dès large',
      )(c).bodyMedium(c).textColor(Colors.purple).hiddenFrom(WindowSize.large),
      const L(
        ko: 'medium까지',
        en: 'up to medium',
        ja: 'medium まで',
        zh: '到 medium 为止',
        es: 'hasta medium',
        fr: 'jusqu\'à medium',
      )(c).bodyMedium(c).textColor(Colors.green).visibleUpTo(WindowSize.medium),
    ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
  ),
);

Widget _transformDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // compact보다 좁은 클래스는 없으니 1.x의 onMobile과 같습니다',
    en:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // nothing is narrower than compact, so this is 1.x onMobile',
    ja:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // compact より狭いクラスはないので 1.x の onMobile と同じです',
    zh:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // 没有比 compact 更窄的类别，所以这等同于 1.x 的 onMobile',
    es:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // nada es más estrecho que compact, así que esto es onMobile de 1.x',
    fr:
        'widget\n'
        '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
        '\n'
        'widget\n'
        '  .onAtMost(WindowSize.compact, (w) => w.paddingAll(16))\n'
        '  // rien n\'est plus étroit que compact : c\'est le onMobile de 1.x',
  ),
  caption: const L(
    ko: '위쪽은 넓어질 때 여백이 붙고, 아래쪽은 좁아질 때 붙습니다.',
    en:
        'The first gains padding as the window grows; the second as it '
        'shrinks.',
    ja: '上はウィンドウが広がると余白が付き、下は狭まると付きます。',
    zh: '上面那个在窗口变宽时加内边距，下面那个在变窄时加。',
    es:
        'El primero gana relleno al crecer la ventana; el segundo, al '
        'encogerse.',
    fr:
        'Le premier gagne du rembourrage quand la fenêtre s\'élargit ; le '
        'second quand elle rétrécit.',
  ),
  child: Builder(
    builder: (c) => [
      const L(
            ko: 'onAtLeast(medium): 넓어지면 여백',
            en: 'onAtLeast(medium): padded when wider',
            ja: 'onAtLeast(medium): 広いと余白',
            zh: 'onAtLeast(medium)：变宽时加边距',
            es: 'onAtLeast(medium): con relleno si es más ancho',
            fr: 'onAtLeast(medium) : rembourré si plus large',
          )(c)
          .bodySmall(c)
          .box(
            padding: const EdgeInsets.all(6),
            color: Theme.of(c).colorScheme.secondaryContainer,
            radius: 6,
          )
          .onAtLeast(WindowSize.medium, (w) => w.paddingAll(14)),
      const L(
            ko: 'onAtMost(compact): 좁아지면 여백',
            en: 'onAtMost(compact): padded when narrower',
            ja: 'onAtMost(compact): 狭いと余白',
            zh: 'onAtMost(compact)：变窄时加边距',
            es: 'onAtMost(compact): con relleno si es más estrecho',
            fr: 'onAtMost(compact) : rembourré si plus étroit',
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
      ko: '컴포넌트에 주어진 폭을 기준으로 창 크기 클래스를 다시 계산합니다.',
      en:
          'Recomputes the window size class from the width a component was '
          'given.',
      ja:
          'コンポーネントに与えられた幅から、ウィンドウサイズクラスを計算し'
          '直します。',
      zh: '按分给组件的宽度，重新计算窗口尺寸类别。',
      es:
          'Recalcula la clase de tamaño de ventana a partir del ancho que recibe '
          'el componente.',
      fr:
          'Recalcule la classe de taille de fenêtre à partir de la largeur '
          'donnée au composant.',
    ),
  ),
  const DocText(
    L(
      ko:
          '공식 가이드는 반응형 결정을 둘로 나눕니다. 앱 창이 페이지의 골격을 '
          '정하고, 컴포넌트에 주어진 공간이 그 컴포넌트의 배치를 정합니다. '
          '1.x에는 앞쪽 절반만 있었습니다. 그래서 300dp짜리 사이드바 안에 든 '
          '카드도 1800dp 화면 기준으로 배치됐습니다.',
      en:
          'Official guidance splits responsive decisions in two: the app window '
          'decides the page skeleton, and the space a component is given decides '
          'how that component arranges itself. 1.x had only the first half, so a '
          'card sitting in a 300dp sidebar still laid itself out for an 1800dp '
          'screen.',
      ja:
          '公式ガイドはレスポンシブの判断を二つに分けます。アプリのウィンドウが'
          'ページの骨格を決め、コンポーネントに与えられた空間がそのコンポーネント'
          'の並べ方を決める、という分け方です。1.x には前半しかなく、300dp の'
          'サイドバーに入ったカードも 1800dp の画面を基準に並んでいました。',
      zh:
          '官方指南把响应式决策分成两层：应用窗口决定页面骨架，分给组件的空间'
          '决定这个组件自己怎么排。1.x 只有前一半，于是放在 300dp 侧栏里的卡片，'
          '仍然按 1800dp 的屏幕来排版。',
      es:
          'La guía oficial separa las decisiones adaptables en dos: la ventana '
          'de la app define el esqueleto de la página, y el espacio que recibe '
          'un componente define cómo se organiza ese componente. 1.x solo tenía '
          'la primera mitad, así que una tarjeta dentro de una barra lateral de '
          '300dp se maquetaba igualmente para una pantalla de 1800dp.',
      fr:
          'Le guide officiel sépare les décisions adaptatives en deux : la '
          'fenêtre de l\'application définit le squelette de la page, et '
          'l\'espace donné à un composant définit comment ce composant '
          's\'organise. 1.x n\'avait que la première moitié : une carte posée '
          'dans une barre latérale de 300dp se disposait quand même pour un '
          'écran de 1800dp.',
    ),
  ),
  const CodeBlock(
    L(
      ko:
          'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // 창이 아무리 넓어도 여기서 windowSize는 compact입니다.\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
      en:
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
      ja:
          'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // ウィンドウがどれだけ広くても、ここでの windowSize は compact です。\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
      zh:
          'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // 无论窗口多宽，这里的 windowSize 都是 compact。\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
      es:
          'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // aquí windowSize es compact, por ancha que sea la ventana.\n'
          '    builder: (context) => Responsive.widget(\n'
          '      context,\n'
          '      compact: () => const Stacked(),\n'
          '      medium: () => const SideBySide(),\n'
          '    ),\n'
          '  ),\n'
          ')',
      fr:
          'SizedBox(\n'
          '  width: 280,\n'
          '  child: ConstraintScope(\n'
          '    // ici windowSize vaut compact, quelle que soit la fenêtre.\n'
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
  const DocSubheading(
    L(
      ko: '무엇이 리빌드되는가',
      en: 'What rebuilds',
      ja: '何が再ビルドされるか',
      zh: '什么会重建',
      es: 'Qué se reconstruye',
      fr: 'Ce qui se reconstruit',
    ),
  ),
  const DocText(
    L(
      ko:
          '슬롯 안에서 무엇이 리빌드될지는 슬롯이 얼마나 자주 레이아웃되는지가 '
          '아니라 서브트리가 무엇을 읽는지로 정해집니다. ResponsiveScope와 같은 '
          '규칙입니다.',
      en:
          'What rebuilds inside the slot comes down to what the subtree reads, '
          'not to how often the slot is laid out. Same rule as ResponsiveScope.',
      ja:
          'スロットの中で何が再ビルドされるかは、スロットが何回レイアウトされるか'
          'ではなく、サブツリーが何を読むかで決まります。ResponsiveScope と同じ'
          '規則です。',
      zh:
          '插槽里什么会重建，取决于子树读了什么，而不是插槽被布局了多少次。'
          '规则和 ResponsiveScope 一样。',
      es:
          'Lo que se reconstruye dentro del hueco depende de lo que lee el '
          'subárbol, no de cuántas veces se calcula su layout. La misma regla '
          'que ResponsiveScope.',
      fr:
          'Ce qui se reconstruit dans l\'emplacement dépend de ce que lit le '
          'sous-arbre, pas du nombre de fois où l\'emplacement est mis en page. '
          'Même règle que ResponsiveScope.',
    ),
  ),
  const DocTable(
    headers: [
      L(
        ko: 'builder가 읽는 것',
        en: 'What the builder reads',
        ja: 'builder が読むもの',
        zh: 'builder 读了什么',
        es: 'Qué lee el builder',
        fr: 'Ce que lit le builder',
      ),
      L(
        ko: '슬롯 폭 20회 변경',
        en: '20 slot resizes',
        ja: 'スロット幅を 20 回変更',
        zh: '插槽宽度改 20 次',
        es: '20 cambios de ancho',
        fr: '20 redimensionnements',
      ),
      L(ko: '이유', en: 'Why', ja: '理由', zh: '原因', es: 'Por qué', fr: 'Pourquoi'),
    ],
    rows: [
      [
        L(
          ko: '아무것도',
          en: 'nothing',
          ja: '何も読まない',
          zh: '什么都不读',
          es: 'nada',
          fr: 'rien',
        ),
        L.same('0'),
        L(
          ko: '의존하는 게 없어서 한 번만 돕니다',
          en: 'Depends on nothing, so it runs once',
          ja: '依存先がないので一度だけ動きます',
          zh: '没有依赖，只跑一次',
          es: 'No depende de nada, así que corre una vez',
          fr: 'Ne dépend de rien, donc s\'exécute une fois',
        ),
      ],
      [
        L.same('`context.windowSize`'),
        L(
          ko: '0 (경계를 넘을 때만 1)',
          en: '0 (1 per crossing)',
          ja: '0（境界を越えるたびに 1）',
          zh: '0（每越过一次阈值为 1）',
          es: '0 (1 por cada cruce)',
          fr: '0 (1 à chaque franchissement)',
        ),
        L(
          ko: '클래스가 바뀔 때만',
          en: 'Only when the class changes',
          ja: 'クラスが変わったときだけ',
          zh: '只有类别变化时',
          es: 'Solo cuando cambia la clase',
          fr: 'Seulement quand la classe change',
        ),
      ],
      [
        L.same('`context.windowWidth`'),
        L.same('20'),
        L(
          ko: '요청한 대로 매번',
          en: 'Every change, as asked',
          ja: '要求どおり毎回',
          zh: '每次都重建，如你所求',
          es: 'Cada cambio, como pediste',
          fr: 'À chaque changement, comme demandé',
        ),
      ],
    ],
  ),
  const Callout(
    L(
      ko:
          '이 규칙은 처음에 지켜지지 않았습니다. ConstraintScope가 자식 위젯을 '
          'LayoutBuilder 콜백 안에서 만들고 있었고, 그래서 제약이 바뀔 때마다 '
          'Element.updateChild에 새 인스턴스가 넘어가 서브트리가 통째로 '
          '리빌드됐습니다. 의존성 시스템을 그냥 지나친 셈입니다. 측정해 보니 '
          '클래스 안에서 슬롯을 20번 리사이즈할 때 20번 리빌드됐고, builder가 '
          '클래스를 읽든 너비를 읽든 아무것도 읽지 않든 결과가 같았습니다. '
          '2.0이 내세우는 핵심 주장이 정작 2.0이 새로 넣은 기능에는 적용되지 '
          '않고 있었습니다. 자식 생성을 콜백 바깥으로 올려 고쳤고, 회귀 테스트 '
          '네 개로 고정했습니다.',
      en:
          'This rule did not hold at first. ConstraintScope was building its '
          'child inside the LayoutBuilder callback, so every constraint change '
          'handed Element.updateChild a brand-new instance and force-rebuilt the '
          'subtree, walking straight past the dependency system. Measured: 20 '
          'rebuilds across 20 within-class slot resizes, and the same number '
          'whether the builder read the class, the width, or nothing at all. The '
          'central claim of 2.0 did not apply to the feature 2.0 added. The fix '
          'was to construct the child one level up, and four regression tests '
          'hold it there.',
      ja:
          'この規則は、最初は守られていませんでした。ConstraintScope が子ウィ'
          'ジェットを LayoutBuilder のコールバック内で作っていたため、制約が'
          '変わるたびに Element.updateChild へ新しいインスタンスが渡り、'
          'サブツリーが丸ごと再ビルドされていたのです。依存関係の仕組みを'
          'そのまま素通りしていました。実測では、クラス内でスロットを 20 回'
          'リサイズすると 20 回再ビルドされ、builder がクラスを読もうと幅を'
          '読もうと何も読むまいと結果は同じでした。2.0 の中心的な主張が、'
          '2.0 が追加した機能には当てはまっていなかったわけです。子の生成を'
          'コールバックの外へ出して直し、四つの回帰テストで固定しました。',
      zh:
          '这条规则一开始并不成立。ConstraintScope 把子 widget 建在 '
          'LayoutBuilder 的回调里，于是每次约束变化都会给 Element.updateChild '
          '一个全新实例，强制重建整棵子树，等于绕过了依赖机制。实测：在同一类别'
          '内调整插槽宽度 20 次，就重建 20 次，而且 builder 读类别、读宽度还是'
          '什么都不读，结果都一样。2.0 最核心的主张，恰恰没用在 2.0 新加的功能'
          '上。修法是把子 widget 的构建上提一层，并用四个回归测试固定下来。',
      es:
          'Esta regla no se cumplía al principio. ConstraintScope construía su '
          'hijo dentro del callback de LayoutBuilder, así que cada cambio de '
          'restricciones le pasaba a Element.updateChild una instancia nueva y '
          'forzaba la reconstrucción del subárbol, saltándose el sistema de '
          'dependencias. Medido: 20 reconstrucciones en 20 cambios de ancho '
          'dentro de una misma clase, y el mismo número tanto si el builder leía '
          'la clase como el ancho o nada. La afirmación central de 2.0 no se '
          'aplicaba a la función que 2.0 añadía. Se arregló construyendo el hijo '
          'un nivel más arriba, y cuatro pruebas de regresión lo fijan.',
      fr:
          'Cette règle n\'était pas tenue au départ. ConstraintScope construisait '
          'son enfant dans le callback de LayoutBuilder : chaque changement de '
          'contraintes passait donc une instance toute neuve à '
          'Element.updateChild et forçait la reconstruction du sous-arbre, en '
          'contournant le système de dépendances. Mesuré : 20 reconstructions '
          'pour 20 redimensionnements au sein d\'une même classe, et le même '
          'chiffre que le builder lise la classe, la largeur ou rien du tout. '
          'L\'argument central de 2.0 ne s\'appliquait pas à la fonctionnalité '
          'que 2.0 ajoutait. Corrigé en construisant l\'enfant un niveau plus '
          'haut, et fixé par quatre tests de régression.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '전수 조사에서 찾은 결함',
      en: 'A defect found in review',
      ja: '総点検で見つかった欠陥',
      zh: '全面排查时发现的缺陷',
      es: 'Un defecto encontrado en la revisión',
      fr: 'Un défaut trouvé à la relecture',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _slotDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        '// 같은 위젯, 다른 슬롯\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    en:
        '// Same widget, different slots\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    ja:
        '// 同じウィジェット、違うスロット\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    zh:
        '// 同一个 widget，不同的插槽\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    es:
        '// El mismo widget, huecos distintos\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
    fr:
        '// Le même widget, deux emplacements\n'
        'SizedBox(width: 280, child: ConstraintScope(builder: card))\n'
        'SizedBox(width: 620, child: ConstraintScope(builder: card))',
  ),
  caption: const L(
    ko:
        '창이 extraLarge여도 왼쪽은 compact, 오른쪽은 medium입니다. 폭을 '
        '고정했으니 창 크기와 상관없이 늘 다릅니다.',
    en:
        'Even on an extraLarge window the left slot is compact and the right '
        'one medium. Both widths are fixed, so they disagree at any window '
        'size.',
    ja:
        'ウィンドウが extraLarge でも、左は compact、右は medium です。幅を'
        '固定しているので、ウィンドウの大きさに関係なく常に食い違います。',
    zh:
        '哪怕窗口是 extraLarge，左边仍是 compact，右边是 medium。两者宽度都写死'
        '了，所以在任何窗口尺寸下都不一致。',
    es:
        'Incluso en una ventana extraLarge, el hueco izquierdo es compact y '
        'el derecho medium. Ambos anchos son fijos, así que discrepan con '
        'cualquier tamaño de ventana.',
    fr:
        'Même sur une fenêtre extraLarge, l\'emplacement de gauche est '
        'compact et celui de droite medium. Les deux largeurs sont fixes : '
        'ils divergent quelle que soit la taille de la fenêtre.',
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
              const L(
                ko: 'stacked',
                en: 'stacked',
                ja: 'stacked',
                zh: 'stacked',
                es: 'stacked',
                fr: 'stacked',
              )(context).bodySmall(context),
              const L(
                ko: '슬롯이 좁아서',
                en: 'because the slot is narrow',
                ja: 'スロットが狭いので',
                zh: '因为插槽窄',
                es: 'porque el hueco es estrecho',
                fr: 'parce que l\'emplacement est étroit',
              )(context).bodySmall(context),
            ].column(crossAxisAlignment: CrossAxisAlignment.start),
            medium: () => [
              const L.same('side by side')(context).bodySmall(context),
              const Spacing(w: 8),
              const L(
                ko: '넓은 슬롯',
                en: 'wider slot',
                ja: '広いスロット',
                zh: '更宽的插槽',
                es: 'hueco más ancho',
                fr: 'emplacement plus large',
              )(context).bodySmall(context),
            ].row(),
          ),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2)
        .box(
          padding: const EdgeInsets.all(12),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          radius: 10,
        );

// -------------------------------------------------------------- grid/panes

Widget _gridPanes(BuildContext context) => [
  const DocHeading(
    L(
      ko: '그리드와 패널',
      en: 'Grid & panes',
      ja: 'グリッドとペイン',
      zh: '网格与分栏',
      es: 'Rejilla y paneles',
      fr: 'Grille et volets',
    ),
    subtitle: L(
      ko:
          '주어진 폭에 따라 열 수가 바뀌는 그리드와, 자리가 좁으면 세로로 쌓이는 '
          '두 패널.',
      en:
          'A grid whose column count follows the space, and two panes that '
          'stack once the space gets narrow.',
      ja:
          '与えられた幅に応じて列数が変わるグリッドと、狭くなると縦に積まれる'
          '二つのペイン。',
      zh: '列数跟着可用空间变化的网格，以及空间变窄时改为上下堆叠的双栏。',
      es:
          'Una rejilla cuyo número de columnas sigue al espacio, y dos paneles '
          'que se apilan cuando el espacio se estrecha.',
      fr:
          'Une grille dont le nombre de colonnes suit l\'espace, et deux '
          'volets qui s\'empilent quand l\'espace devient étroit.',
    ),
  ),
  const DocText(
    L(
      ko:
          'ResponsiveGrid.extent를 먼저 쓰세요. 카드를 늘어놓은 그리드가 원하는 '
          '건 보통 "3열"보다 "카드 폭이 280 아래로 내려가지 않는 것"입니다. '
          '그렇게 적어두면 1600dp 창에 놓인 300dp 사이드바를 비롯해 어느 '
          '자리에서나 맞고, 임계값을 세어볼 일이 없습니다. 열 수 자체가 '
          '요구사항일 때는 클래스별 생성자를 쓰세요.',
      en:
          'Reach for ResponsiveGrid.extent first. A grid of cards rarely wants '
          'three columns; it wants cards no narrower than 280. Stated that way '
          'it is right in every slot, a 300dp sidebar on a 1600dp window '
          'included, and there is no breakpoint to count. The per-class '
          'constructor is for when the column count is itself the requirement.',
      ja:
          'まず ResponsiveGrid.extent を使ってください。カードを並べたグリッドが'
          '欲しいのは「3 列」よりも「カードを 280 より狭くしないこと」です。'
          'そう書いておけば、1600dp のウィンドウに置かれた 300dp のサイドバーを'
          '含め、どの場所でも合い、しきい値を数える必要がありません。列数そのものが'
          '要件のときはクラス別のコンストラクタを使います。',
      zh:
          '优先用 ResponsiveGrid.extent。一组卡片想要的多半是「卡片不窄于 '
          '280」，而不是「三列」。这样写出来，它在任何位置都对，包括 1600dp '
          '窗口里的 300dp 侧栏，也不用去数阈值。列数本身就是需求时，才用按类别的'
          '构造函数。',
      es:
          'Usa ResponsiveGrid.extent primero. Una rejilla de tarjetas casi '
          'nunca quiere "tres columnas": quiere "tarjetas no más estrechas que '
          '280". Dicho así acierta en cualquier hueco, incluida una barra '
          'lateral de 300dp en una ventana de 1600dp, y no hay umbrales que '
          'contar. El constructor por clase es para cuando el número de '
          'columnas es el requisito.',
      fr:
          'Prenez ResponsiveGrid.extent d\'abord. Une grille de cartes veut '
          'rarement « trois colonnes » : elle veut « des cartes pas plus '
          'étroites que 280 ». Dit ainsi, c\'est juste dans n\'importe quel '
          'emplacement, y compris une barre latérale de 300dp sur une fenêtre '
          'de 1600dp, et il n\'y a aucun seuil à compter. Le constructeur par '
          'classe sert quand le nombre de colonnes est l\'exigence.',
    ),
  ),
  _gridDemo(context),
  const DocText(
    L(
      ko:
          '.extent는 자기 제약을 읽으므로, 폭이 바뀌면 배치를 다시 계산합니다. '
          '열 수가 그대로여도 이 계산은 매번 돌고, 그때마다 행 위젯은 새로 '
          '만들어집니다. 그대로 넘어가는 것은 호출자가 그리드 바깥에서 만들어 둔 '
          '자식 인스턴스입니다. 열 수가 유지되는 동안 다시 빌드되는 자식은 하나도 '
          '없습니다. 열 수가 바뀔 때 다시 빌드되는 것은 다른 행으로 옮겨간 '
          '자식뿐입니다. 클래스로 열 수를 정하는 쪽에는 LayoutBuilder가 없어서, '
          '클래스가 그대로인 동안에는 위젯 자체가 돌지 않습니다.',
      en:
          '.extent reads its own constraints, so a width change re-runs the '
          'arrangement. That runs on every pixel, column count or no, and each '
          'run builds fresh rows. What passes straight through is the children, '
          'the instances the caller built above the grid: not one of them '
          'rebuilds while the column count holds. When the count changes, the '
          'only children that rebuild are the ones that moved into a different '
          'row. The per-class constructor has no LayoutBuilder at all, so while '
          'the class holds the widget itself does not run.',
      ja:
          '.extent は自分の制約を読むので、幅が変わると並べ方を計算し直します。'
          '列数が同じでもこの計算は毎回走り、そのたびに行のウィジェットは作り直され'
          'ます。そのまま渡るのは、呼び出し側がグリッドの外で作った子の'
          'インスタンスです。列数が保たれているあいだ、再ビルドされる子は一つも'
          'ありません。列数が変わるときに再ビルドされるのは、別の行へ移った子だけ'
          'です。クラスで列数を決めるほうは LayoutBuilder を持たないので、クラスが'
          '変わらないあいだはウィジェット自体が動きません。',
      zh:
          '.extent 读的是自己的约束，所以宽度一变就重新算一遍排布。列数没变也照样'
          '每次都算，每次都会新建行 widget。原样传下去的是调用方在网格外面建好的'
          '子组件实例：只要列数不变，没有一个子组件会重建。列数变了时，重建的也'
          '只有换到另一行的那些子组件。按类别决定列数的那个构造函数没有 '
          'LayoutBuilder，类别不变时组件本身根本不会跑。',
      es:
          '.extent lee sus propias restricciones, así que un cambio de ancho '
          'recalcula la disposición. Eso ocurre con cada píxel, cambie o no el '
          'número de columnas, y cada vuelta construye filas nuevas. Lo que '
          'pasa tal cual son los hijos, las instancias que creó quien llama por '
          'encima de la rejilla: ninguno se reconstruye mientras el número de '
          'columnas se mantiene. Cuando ese número cambia, los únicos hijos que '
          'se reconstruyen son los que pasaron a otra fila. El constructor por '
          'clase no tiene LayoutBuilder, así que mientras la clase se mantiene '
          'el widget ni se ejecuta.',
      fr:
          '.extent lit ses propres contraintes : un changement de largeur '
          'recalcule donc la disposition. Ce calcul tourne à chaque pixel, que '
          'le nombre de colonnes bouge ou non, et chaque passage construit de '
          'nouvelles lignes. Ce qui passe tel quel, ce sont les enfants, les '
          'instances créées par l\'appelant au-dessus de la grille : aucun ne se '
          'reconstruit tant que le nombre de colonnes tient. Quand ce nombre '
          'change, les seuls enfants qui se reconstruisent sont ceux qui sont '
          'passés dans une autre ligne. Le constructeur par classe n\'a pas de '
          'LayoutBuilder : tant que la classe tient, le widget lui-même ne '
          's\'exécute pas.',
    ),
  ),
  const DocSubheading(
    L(
      ko: 'TwoPane — 나란히, 좁으면 세로로',
      en: 'TwoPane — side by side, stacked when narrow',
      ja: 'TwoPane — 横並び、狭ければ縦積み',
      zh: 'TwoPane — 并排，窄了就上下堆叠',
      es: 'TwoPane: en paralelo, apilados cuando hay poco espacio',
      fr: 'TwoPane : côte à côte, empilés quand c\'est étroit',
    ),
  ),
  const DocText(
    L(
      ko:
          '두 패널은 두 배치 모두에 나옵니다. 직접 쓰면 한쪽 분기에는 Row와 '
          'Expanded 둘과 간격, 다른 쪽 분기에는 Column과 간격을 호출 지점마다 '
          '다시 적게 됩니다. TwoPane은 그 배선을 한 번만 적습니다. 기준이 되는 '
          'from은 WindowSize 값이라 "이 클래스부터 가로"를 인자로 넘길 수 '
          '있습니다. Responsive.widget의 이름 있는 인자로는 같은 조건을 손으로 '
          '쓴 switch 없이 표현할 수 없습니다.',
      en:
          'Both panes appear in both arrangements. Rolled by hand, that means a '
          'Row with two Expandeds and a gap in one branch, a Column with a gap '
          'in the other, written again at every call site. TwoPane writes that '
          'plumbing once. Its from is a WindowSize value, so "a row from this '
          'class upward" goes in as an argument; the named parameters of '
          'Responsive.widget cannot say it without a hand-written switch.',
      ja:
          '二つのペインはどちらの配置にも現れます。手で書くと、一方の分岐に Row '
          'と Expanded 二つと間隔、もう一方に Column と間隔を、呼び出し箇所ごとに'
          '書き直すことになります。TwoPane はその配線を一度だけ書きます。基準と'
          'なる from は WindowSize の値なので、「このクラスから横並び」を引数と'
          'して渡せます。Responsive.widget の名前付き引数では、同じ条件を手書きの '
          'switch なしに表現できません。',
      zh:
          '两栏在两种排布里都在。手写的话，一个分支要写 Row、两个 Expanded 和'
          '间距，另一个分支要写 Column 和间距，每个调用点都得重复一遍。TwoPane '
          '把这段接线只写一次。它的 from 是一个 WindowSize 值，所以「从这个类别起'
          '并排」可以当参数传进去；Responsive.widget 的命名参数要表达同一个条件，'
          '就得自己写 switch。',
      es:
          'Los dos paneles aparecen en ambas disposiciones. A mano eso '
          'significa un Row con dos Expanded y un hueco en una rama, y un '
          'Column con un hueco en la otra, repetidos en cada punto de uso. '
          'TwoPane escribe ese cableado una sola vez. Su from es un valor de '
          'WindowSize, así que "una fila desde esta clase hacia arriba" entra '
          'como argumento; los parámetros con nombre de Responsive.widget no '
          'pueden decirlo sin un switch escrito a mano.',
      fr:
          'Les deux volets apparaissent dans les deux dispositions. À la main, '
          'cela veut dire un Row avec deux Expanded et un espace dans une '
          'branche, un Column avec un espace dans l\'autre, réécrits à chaque '
          'point d\'appel. TwoPane écrit ce câblage une seule fois. Son from '
          'est une valeur WindowSize : « une ligne à partir de cette classe » '
          'passe donc en argument, là où les paramètres nommés de '
          'Responsive.widget ne savent pas l\'exprimer sans un switch écrit à '
          'la main.',
    ),
  ),
  const DocText(
    L(
      ko:
          '어느 쪽 패널도 사라지지 않습니다. 쌓기가 바꾸는 것은 축뿐입니다. '
          'start가 먼저, end가 그다음이라는 순서는 가로로 놓일 때나 세로로 '
          '쌓일 때나 같습니다. 그래서 실수로 한쪽을 빠뜨릴 호출 지점이 '
          '없습니다. 한쪽이 다른 쪽을 대체해야 하는 화면이라면 Responsive.widget'
          '이 그 자리입니다. 기준 폭 아래에서 한쪽을 숨기면 내용이 사라지고, '
          '되살리려면 네비게이션 상태가 필요합니다. 그건 레이아웃 위젯이 아니라 '
          '앱이 들고 있어야 할 것입니다.',
      en:
          'Neither pane is ever dropped. Stacking changes the axis and nothing '
          'else: start comes first and end after it, beside it in a row and '
          'below it in a column, so there is no call site where one can go '
          'missing by accident. If one pane really should replace the other, '
          'that is Responsive.widget. Hiding a pane below the breakpoint loses '
          'content, and getting it back needs navigation state, which belongs '
          'to the app and not to a layout widget.',
      ja:
          'どちらのペインも消えません。積んでも変わるのは軸だけです。start が'
          '先、end が後という順番は、横並びでも縦積みでも同じです。だから'
          'うっかり片方を落とす呼び出し箇所がありません。片方が他方を置き換える'
          'べき画面なら、Responsive.widget の出番です。しきい値より狭いところで'
          '片方を隠すと内容が失われ、戻すにはナビゲーションの状態が必要になり'
          'ます。それはレイアウトウィジェットではなくアプリが持つものです。',
      zh:
          '两栏都不会消失。堆叠改的只是轴：start 在前、end 在后，并排时在旁边，'
          '堆叠时在下面，所以没有哪个调用点会不小心漏掉一栏。如果一栏确实该替换掉'
          '另一栏，那是 Responsive.widget 的位置。在阈值以下把一栏藏起来就会丢'
          '内容，要找回来得有导航状态，而那是应用该拿着的东西，不是布局组件的事。',
      es:
          'Ningún panel desaparece. Apilar cambia el eje y nada más: start va '
          'primero y end después, al lado en una fila y debajo en una columna, '
          'así que no hay punto de uso donde uno se pierda por descuido. Si un '
          'panel debe reemplazar de verdad al otro, eso es Responsive.widget. '
          'Ocultar un panel por debajo del umbral pierde contenido, y '
          'recuperarlo exige estado de navegación, que es de la app y no de un '
          'widget de disposición.',
      fr:
          'Aucun volet ne disparaît. Empiler ne change que l\'axe : start vient '
          'd\'abord et end ensuite, à côté dans une ligne et en dessous dans '
          'une colonne, donc aucun point d\'appel ne peut en perdre un par '
          'inadvertance. Si un volet doit vraiment remplacer l\'autre, c\'est '
          'le rôle de Responsive.widget. Masquer un volet sous le seuil fait '
          'perdre du contenu, et le récupérer demande un état de navigation, '
          'qui appartient à l\'application et non à un widget de disposition.',
    ),
  ),
  _twoPaneDemo(context),
  const Callout(
    L(
      ko:
          '둘 다 폭이 정해진 자리에 놓여야 합니다. 칸이 Expanded라서, 가로 스크롤 '
          '뷰 안에서는 나눌 폭이 없습니다. TwoPane은 가로로 놓일 때의 '
          '이야기이고, 쌓인 뒤에는 상관없습니다. 교차축 정렬도 둘 다 '
          '고정입니다. 가로줄에서는 start, 세로로는 stretch이고 바꿀 파라미터가 '
          '없습니다. 다른 정렬이 필요하면 Row나 Column을 직접 만들어야 합니다.',
      en:
          'Both want a slot of known width. The cells are Expanded, and inside '
          'a horizontal scroll view there is nothing for them to divide; for '
          'TwoPane that applies to the row, not to the stack. Cross-axis '
          'alignment is fixed in both as well: start across a row, stretch down '
          'a column, with no parameter to change it. Other alignments mean '
          'building the row or column yourself.',
      ja:
          '二つとも幅が決まった場所に置く必要があります。枠が Expanded なので、'
          '横スクロールビューの中には分ける幅がありません。TwoPane については'
          '横並びのときの話で、積まれたあとは関係ありません。交差軸の揃え方も'
          '両方で固定です。横の行では start、縦では stretch で、変える'
          'パラメータはありません。ほかの揃え方が必要なら Row や Column を自分で'
          '組むことになります。',
      zh:
          '两者都要放在宽度确定的位置上。格子是 Expanded，横向滚动视图里没有宽度'
          '可分；对 TwoPane 来说这只针对并排那一侧，堆叠之后就无关了。交叉轴对齐'
          '在两者里也都是固定的：横排时是 start，纵向是 stretch，没有参数可改。'
          '要别的对齐只能自己搭 Row 或 Column。',
      es:
          'Los dos quieren un hueco de ancho conocido. Las celdas son Expanded '
          'y dentro de un scroll horizontal no hay nada que repartir; en '
          'TwoPane eso vale para la fila, no para la pila. La alineación en el '
          'eje cruzado también es fija en ambos: start a lo ancho de una fila, '
          'stretch a lo largo de una columna, sin parámetro que lo cambie. '
          'Otras alineaciones implican montar la fila o la columna a mano.',
      fr:
          'Les deux veulent un emplacement de largeur connue. Les cellules sont '
          'des Expanded et, dans une vue à défilement horizontal, elles n\'ont '
          'rien à partager ; pour TwoPane cela concerne la ligne, pas la pile. '
          'L\'alignement transversal est fixe dans les deux aussi : start en '
          'travers d\'une ligne, stretch le long d\'une colonne, sans paramètre '
          'pour en changer. Pour d\'autres alignements, il faut construire la '
          'ligne ou la colonne soi-même.',
    ),
    tone: CalloutTone.warning,
    title: L(
      ko: '두 위젯에 똑같이 걸리는 제약',
      en: 'Limits both widgets share',
      ja: '両方に共通する制約',
      zh: '两者共同的限制',
      es: 'Límites comunes a los dos',
      fr: 'Limites communes aux deux',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _gridDemo(BuildContext context) => LiveDemo(
  code: const L.same(
    'ResponsiveGrid.extent(\n'
    '  minItemWidth: 160,\n'
    '  spacing: 10,\n'
    '  children: cards,\n'
    ')',
  ),
  caption: const L(
    ko:
        '창을 넓히고 좁혀 보세요. 카드 폭이 160 아래로 내려가기 직전에 열 수가 '
        '줄어듭니다.',
    en:
        'Widen and narrow the window. The column count drops just before a '
        'card would go under 160.',
    ja:
        'ウィンドウを広げたり狭めたりしてみてください。カードが 160 を下回る'
        '直前に列数が減ります。',
    zh: '把窗口拉宽再拉窄。就在卡片要低于 160 之前，列数会减少。',
    es:
        'Ensancha y estrecha la ventana: el número de columnas baja justo antes '
        'de que una tarjeta quede por debajo de 160.',
    fr:
        'Élargissez puis rétrécissez la fenêtre : le nombre de colonnes diminue '
        'juste avant qu\'une carte passe sous 160.',
  ),
  child: ResponsiveGrid.extent(
    minItemWidth: 160,
    spacing: 10,
    children: [
      for (var i = 1; i <= 6; i++)
        'card $i'
            .bodySmall(context)
            .center()
            .box(
              padding: const EdgeInsets.symmetric(vertical: 18),
              color: Theme.of(context).colorScheme.primaryContainer,
              radius: 8,
            ),
    ],
  ),
);

Widget _twoPaneDemo(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  Widget pane(String label, Color color) => label
      .bodySmall(context)
      .center()
      .box(
        padding: const EdgeInsets.symmetric(vertical: 24),
        color: color,
        radius: 8,
      );

  return LiveDemo(
    code: const L.same(
      'TwoPane(\n'
      '  start: const ListPane(),\n'
      '  end: const DetailPane(),\n'
      '  startFlex: 2,\n'
      '  endFlex: 3,\n'
      '  gap: 12,\n'
      ')',
    ),
    caption: const L(
      ko:
          'expanded 아래로 내려가면 나란히 있던 둘이 세로로 쌓입니다. 둘 다 계속 '
          '보입니다.',
      en:
          'Below expanded the two swap from side by side to stacked. Both stay '
          'on screen.',
      ja:
          'expanded を下回ると、横並びだった二つが縦に積まれます。どちらも画面に'
          '残ります。',
      zh: '低于 expanded 时，并排的两栏改为上下堆叠。两者都还在。',
      es:
          'Por debajo de expanded, los dos pasan de lado a lado a apilados. '
          'Ambos siguen en pantalla.',
      fr:
          'En dessous d\'expanded, les deux passent de côte à côte à empilés. '
          'Les deux restent à l\'écran.',
    ),
    child: TwoPane(
      startFlex: 2,
      endFlex: 3,
      gap: 12,
      start: pane('list', scheme.secondaryContainer),
      end: pane('detail', scheme.tertiaryContainer),
    ),
  );
}

// -------------------------------------------------------------------- perf

Widget _perf(BuildContext context) => [
  const DocHeading(
    L(
      ko: '성능',
      en: 'Performance',
      ja: 'パフォーマンス',
      zh: '性能',
      es: 'Rendimiento',
      fr: 'Performances',
    ),
    subtitle: L(
      ko:
          '리빌드 횟수와 프레임 시간을 실제로 재어 정리했습니다. 리빌드 표는 '
          '테스트가, 프레임 시간 표는 벤치마크가 뒷받침합니다.',
      en:
          'Rebuild counts and frame timings, measured. The rebuild table is '
          'backed by tests, the frame-cost table by a benchmark.',
      ja:
          '再ビルド回数とフレーム時間の実測値です。再ビルドの表はテストが、'
          'フレーム時間の表はベンチマークが裏づけています。',
      zh:
          '重建次数与帧耗时的实测结果。重建那张表由测试支撑，帧耗时那张表由基准'
          '测试支撑。',
      es:
          'Recuentos de reconstrucción y tiempos de fotograma, medidos. La tabla '
          'de reconstrucciones la respaldan pruebas; la de coste por fotograma, '
          'un benchmark.',
      fr:
          'Nombres de reconstructions et temps de frame, mesurés. Le tableau des '
          'reconstructions est adossé à des tests, celui du coût par frame à un '
          'benchmark.',
    ),
  ),
  const DocSubheading(
    L(
      ko: '리빌드 횟수 — 실제 1.1.0 코드를 같은 하네스로 측정',
      en: 'Rebuild counts, measured against real 1.1.0 on the same harness',
      ja: '再ビルド回数 — 実際の 1.1.0 を同じハーネスで計測',
      zh: '重建次数 — 用同一套测试环境对比真实的 1.1.0',
      es:
          'Reconstrucciones, medidas contra el 1.1.0 real con el mismo banco '
          'de pruebas',
      fr:
          'Nombre de reconstructions, mesuré face au vrai 1.1.0 sur le même '
          'banc d\'essai',
    ),
  ),
  const DocTable(
    headers: [
      L(
        ko: '20프레임 동안',
        en: 'Over 20 frames',
        ja: '20 フレーム中',
        zh: '20 帧内',
        es: 'En 20 fotogramas',
        fr: 'Sur 20 frames',
      ),
      L.same('1.1.0'),
      L.same('2.0.0'),
    ],
    rows: [
      [
        L(
          ko: '같은 클래스 안에서 리사이즈',
          en: 'Resize inside one class',
          ja: '同じクラス内でリサイズ',
          zh: '同一类别内调整大小',
          es: 'Redimensionar dentro de una clase',
          fr: 'Redimensionner dans une même classe',
        ),
        L.same('20'),
        L.same('0'),
      ],
      [L.same('`Responsive.value`'), L.same('20'), L.same('0')],
      [
        L(
          ko: '임계값 넘기',
          en: 'Crossing a threshold',
          ja: 'しきい値をまたぐ',
          zh: '越过阈值',
          es: 'Cruzar un umbral',
          fr: 'Franchir un seuil',
        ),
        L.same('—'),
        L.same('1'),
      ],
      [
        L(
          ko: '`ResponsiveGrid.extent` 리사이즈, 열 수 유지',
          en: '`ResponsiveGrid.extent` resize, column count held',
          ja: '`ResponsiveGrid.extent` のリサイズ、列数は同じ',
          zh: '`ResponsiveGrid.extent` 调整宽度，列数不变',
          es: 'Redimensionar `ResponsiveGrid.extent`, mismas columnas',
          fr: 'Redimensionner `ResponsiveGrid.extent`, colonnes inchangées',
        ),
        L.same('—'),
        L(
          ko: '자식 0 (배치는 20회)',
          en: '0 children (20 arrangements)',
          ja: '子 0（配置は 20 回）',
          zh: '子组件 0（排布 20 次）',
          es: '0 hijos (20 disposiciones)',
          fr: '0 enfants (20 dispositions)',
        ),
      ],
      [
        L(
          ko: '클래스별 `ResponsiveGrid`와 `TwoPane`, 클래스 유지',
          en: '`ResponsiveGrid` by class and `TwoPane`, inside one class',
          ja: 'クラス別 `ResponsiveGrid` と `TwoPane`、同じクラス内',
          zh: '按类别的 `ResponsiveGrid` 和 `TwoPane`，同一类别内',
          es: '`ResponsiveGrid` por clase y `TwoPane`, dentro de una clase',
          fr: '`ResponsiveGrid` par classe et `TwoPane`, dans une même classe',
        ),
        L.same('—'),
        L.same('0'),
      ],
      [
        L(
          ko: '`TwoPane`, 클래스가 바뀔 때',
          en: '`TwoPane`, when the class changes',
          ja: '`TwoPane`、クラスが変わるとき',
          zh: '`TwoPane`，类别发生变化时',
          es: '`TwoPane`, cuando cambia la clase',
          fr: '`TwoPane`, quand la classe change',
        ),
        L.same('—'),
        L.same('1'),
      ],
      [
        L(
          ko: '소프트 키보드 / 높이 변경',
          en: 'Soft keyboard or height change',
          ja: 'ソフトキーボード・高さの変化',
          zh: '软键盘或高度变化',
          es: 'Teclado virtual o cambio de alto',
          fr: 'Clavier virtuel ou changement de hauteur',
        ),
        L.same('0'),
        L.same('0'),
      ],
      [
        L(
          ko: '스코프 없이 클래스 읽기',
          en: 'Reading the class with no scope',
          ja: 'スコープなしでクラスを読む',
          zh: '没有 scope 时读取类别',
          es: 'Leer la clase sin scope',
          fr: 'Lire la classe sans scope',
        ),
        L.same('—'),
        L.same('20'),
      ],
    ],
  ),
  const DocText(
    L(
      ko:
          '키보드와 높이 줄은 1.1.0에서도 이미 0이었습니다. 고친 게 아니라 '
          '테스트로 고정해 둔 것입니다. 중요한 건 마지막 줄입니다. 이 0을 만드는 '
          '건 enum이 아니라 ResponsiveScope입니다.',
      en:
          'The keyboard and height rows were already 0 in 1.1.0. They are pinned '
          'by a test, not fixed. The last row is the one that matters: what buys '
          'you the zero is the ResponsiveScope, not the enum.',
      ja:
          'キーボードと高さの行は 1.1.0 の時点ですでに 0 でした。直したのでは'
          'なく、テストで固定しただけです。大事なのは最後の行です。この 0 を'
          '生むのは enum ではなく ResponsiveScope です。',
      zh:
          '键盘和高度这两行在 1.1.0 里本来就是 0，不是修好的，只是用测试固定住了。'
          '真正要看的是最后一行：带来这个 0 的是 ResponsiveScope，不是枚举。',
      es:
          'Las filas del teclado y del alto ya daban 0 en 1.1.0: están fijadas '
          'por una prueba, no arregladas. La fila importante es la última: lo '
          'que te da el cero es el ResponsiveScope, no el enum.',
      fr:
          'Les lignes clavier et hauteur étaient déjà à 0 en 1.1.0 : elles sont '
          'fixées par un test, pas corrigées. La ligne qui compte est la '
          'dernière : ce qui donne le zéro, c\'est le ResponsiveScope, pas '
          'l\'enum.',
    ),
  ),
  _rebuildRaceDemo(context),
  const DocSubheading(
    L(
      ko: '프레임 시간 — 실제 앱, A/B 교대 여섯 쌍의 중앙값',
      en: 'Frame cost in a real app, median of six alternating A/B pairs',
      ja: 'フレーム時間 — 実アプリ、A/B 交互 6 組の中央値',
      zh: '帧耗时 — 真实应用，A/B 交替六组的中位数',
      es:
          'Coste por fotograma en una app real, mediana de seis pares A/B '
          'alternos',
      fr:
          'Coût par frame dans une vraie application, médiane de six paires '
          'A/B alternées',
    ),
  ),
  const DocTable(
    headers: [
      L(
        ko: '프레임당',
        en: 'Per frame',
        ja: '1 フレームあたり',
        zh: '每帧',
        es: 'Por fotograma',
        fr: 'Par frame',
      ),
      L.same('2.1.0'),
      L(
        ko: '모든 소비자가 리빌드될 때',
        en: 'Every consumer rebuilding',
        ja: '全消費側が再ビルドする場合',
        zh: '所有消费方都重建时',
        es: 'Con todos los consumidores reconstruyendo',
        fr: 'Avec tous les consommateurs reconstruits',
      ),
      L(
        ko: '비율',
        en: 'Ratio',
        ja: '比',
        zh: '比值',
        es: 'Relación',
        fr: 'Rapport',
      ),
    ],
    rows: [
      [
        L(
          ko: '클래스 안에서',
          en: 'Inside one class',
          ja: 'クラス内',
          zh: '同一类别内',
          es: 'Dentro de una clase',
          fr: 'Dans une même classe',
        ),
        L.same('3,282 µs'),
        L.same('4,772 µs'),
        L.same('1.36× (1.08–1.88)'),
      ],
      [
        L(
          ko: '임계값 넘기',
          en: 'Crossing',
          ja: 'しきい値をまたぐ',
          zh: '越过阈值',
          es: 'Al cruzar',
          fr: 'Au franchissement',
        ),
        L.same('4,376 µs'),
        L.same('4,400 µs'),
        L(
          ko: '차이를 잴 수 없음',
          en: 'no measurable difference',
          ja: '有意差なし',
          zh: '测不出差异',
          es: 'sin diferencia medible',
          fr: 'aucune différence mesurable',
        ),
      ],
      [
        L(
          ko: '500→1700dp 전체 드래그',
          en: 'A full drag, 500→1700dp',
          ja: '500→1700dp を通しでドラッグ',
          zh: '从 500 拖到 1700dp',
          es: 'Un arrastre completo, 500→1700dp',
          fr: 'Un glissement complet, 500→1700dp',
        ),
        L.same('2,316 µs'),
        L.same('4,329 µs'),
        L.same('1.67× (1.29–2.12)'),
      ],
    ],
  ),
  const Callout(
    L(
      ko:
          '이 앱에서 체감하는 이득은 1.7배쯤입니다. 합성 벤치마크가 3.6배로 '
          '나오는 건 빌드와 알림 비용만 재기 때문입니다. 창을 리사이즈하면 아무 '
          '위젯도 리빌드되지 않아도 보이는 트리 전체에 레이아웃 패스가 돌고, '
          '실제 앱에서는 레이아웃이 프레임 비용의 대부분을 차지합니다. 리빌드 '
          '횟수가 정확히 0인 건 맞지만, 그게 프레임 시간에서 차지하는 몫은 '
          '작습니다. 2.0에서 같은 드래그를 재면 1.27배였습니다. 그 사이에 '
          '라이브러리가 빨라진 것은 아닙니다. 2.1.0에서 이 페이지에 섹션이 두 개 '
          '늘었고, 모든 소비자가 리빌드되는 쪽이 다시 할 일이 그만큼 많아진 '
          '것입니다. 1.7배는 이런 모양의 앱에 대한 수치로 읽으세요.',
      en:
          'On this app the win is about 1.7×. The isolated benchmark reports '
          '3.6× because it measures build-and-notify work alone. Resizing a '
          'window forces a layout pass over the visible tree whether or not '
          'anything rebuilds, and in a real app layout is most of the frame. '
          'The rebuild count really is zero; the share of frame time it '
          'accounts for is small. Measured on 2.0 the same drag read 1.27×. '
          'The library did not speed up in between. 2.1.0 added two sections '
          'to this page, so the arm where every consumer rebuilds has that '
          'much more to redo. Read 1.7× as a figure for an app of this shape.',
      ja:
          'このアプリで体感できる差は 1.7 倍ほどです。合成ベンチマークが '
          '3.6 倍になるのは、ビルドと通知のコストだけを測っているからです。'
          'ウィンドウをリサイズすると、何も再ビルドされなくても可視ツリー全体に'
          'レイアウトパスが走りますし、実アプリではレイアウトがフレーム時間の'
          '大半を占めます。再ビルド回数が 0 なのは本当ですが、それがフレーム'
          '時間に占める割合は小さいのです。2.0 で同じドラッグを測ったときは '
          '1.27 倍でした。その間にライブラリが速くなったわけではありません。'
          '2.1.0 でこのページにセクションが 2 つ増え、全消費側が再ビルドする側の'
          'やり直しがそれだけ増えました。1.7 倍は、この形のアプリについての'
          '数値として読んでください。',
      zh:
          '在这个应用里，收益大约是 1.7 倍。孤立基准测试给出 3.6 倍，是因为它只'
          '量了构建和通知的开销。调整窗口时，哪怕没有任何 widget 重建，可见树'
          '照样要走一遍布局，而真实应用里布局占了帧时间的大头。重建次数确实是 0，'
          '但它在帧时间里占的比重很小。同一段拖拽在 2.0 上量出来是 1.27 倍。'
          '这期间库并没有变快，是 2.1.0 给这个页面加了两节内容，所有消费方都重建'
          '的那一侧要多做的活儿也就更多了。1.7 倍请当作这种形状的应用的数字来读。',
      es:
          'En esta app la ganancia ronda 1,7×. El benchmark aislado da 3,6× '
          'porque solo mide el trabajo de construir y notificar. '
          'Redimensionar una ventana fuerza una pasada de layout sobre el '
          'árbol visible se reconstruya algo o no, y en una app real el '
          'layout es la mayor parte del fotograma. El recuento de '
          'reconstrucciones es cero de verdad; lo que ocupa del tiempo de '
          'fotograma es poco. Medido en 2.0, el mismo arrastre daba 1,27×. La '
          'librería no se aceleró entremedias: 2.1.0 añadió dos secciones a '
          'esta página, así que el lado donde todos los consumidores se '
          'reconstruyen tiene otro tanto que repetir. Lee 1,7× como una cifra '
          'para una app de esta forma.',
      fr:
          'Sur cette application, le gain tourne autour de 1,7×. Le benchmark '
          'isolé annonce 3,6× parce qu\'il ne mesure que le travail de '
          'construction et de notification. Redimensionner une fenêtre force '
          'une passe de layout sur l\'arbre visible, que quelque chose se '
          'reconstruise ou non, et dans une vraie application le layout '
          'occupe l\'essentiel de la frame. Le nombre de reconstructions est '
          'bien nul ; la part de temps de frame qu\'il représente est faible. '
          'Mesuré sur 2.0, le même glissement donnait 1,27×. La bibliothèque '
          'n\'a pas accéléré entre-temps : la 2.1.0 a ajouté deux sections à '
          'cette page, donc le côté où tous les consommateurs se '
          'reconstruisent a autant de plus à refaire. Lisez 1,7× comme un '
          'chiffre pour une application de cette forme.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '벤치마크와 실제 앱의 차이',
      en: 'Benchmark versus real app',
      ja: 'ベンチマークと実アプリの差',
      zh: '基准测试与真实应用的差距',
      es: 'El benchmark frente a una app real',
      fr: 'Le benchmark face à une vraie application',
    ),
  ),
  const DocSubheading(
    L(
      ko: '노드 비용',
      en: 'Node cost',
      ja: 'ノードのコスト',
      zh: '节点开销',
      es: 'Coste en nodos',
      fr: 'Coût en nœuds',
    ),
  ),
  const DocTable(
    headers: [
      L(
        ko: '래퍼',
        en: 'Wrapper',
        ja: 'ラッパー',
        zh: '包装',
        es: 'Envoltorio',
        fr: 'Enveloppe',
      ),
      L(
        ko: '늘어나는 노드',
        en: 'Nodes added',
        ja: '増えるノード',
        zh: '新增节点',
        es: 'Nodos añadidos',
        fr: 'Nœuds ajoutés',
      ),
    ],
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
          ko: '`onTap` — GestureDetector가 세 개를 더 펼칩니다',
          en: '`onTap` — GestureDetector inflates to three more',
          ja: '`onTap` — GestureDetector がさらに三つに展開します',
          zh: '`onTap` — GestureDetector 还会展开出三个',
          es: '`onTap`: GestureDetector se despliega en tres más',
          fr: '`onTap` : GestureDetector se déploie en trois de plus',
        ),
        L.same('4'),
      ],
      [
        L(
          ko:
              '`.box(...)` — 반경을 주면 Container가 DecoratedBox · ClipPath · '
              'Padding으로 펼쳐집니다',
          en:
              '`.box(...)` with a radius — Container inflates to a '
              'DecoratedBox, a ClipPath and a Padding',
          ja:
              '`.box(...)` — 角丸を付けると Container が DecoratedBox・'
              'ClipPath・Padding に展開されます',
          zh:
              '`.box(...)` — 设了圆角时，Container 会展开成 DecoratedBox、'
              'ClipPath 和 Padding',
          es:
              '`.box(...)` con radio: Container se despliega en un '
              'DecoratedBox, un ClipPath y un Padding',
          fr:
              '`.box(...)` avec un rayon : Container se déploie en un '
              'DecoratedBox, un ClipPath et un Padding',
        ),
        L(
          ko: '4 (클립을 끄면 3)',
          en: '4 (3 without the clip)',
          ja: '4（クリップなしなら 3）',
          zh: '4（不裁剪时为 3）',
          es: '4 (3 sin el recorte)',
          fr: '4 (3 sans le rognage)',
        ),
      ],
      [L.same('`Spacing`'), L.same('2')],
      [
        L(
          ko:
              '텍스트 스타일링 7종, 조건부 확장, `Iterable.row`/`.column`, '
              '`Responsive.value`',
          en:
              'All seven text styling members, the conditionals, '
              '`Iterable.row`/`.column`, `Responsive.value`',
          ja:
              'テキストスタイリング 7 種、条件分岐の拡張、'
              '`Iterable.row`/`.column`、`Responsive.value`',
          zh:
              '七个文本样式成员、条件扩展、`Iterable.row`/`.column`、'
              '`Responsive.value`',
          es:
              'Los siete miembros de estilo de texto, los condicionales, '
              '`Iterable.row`/`.column`, `Responsive.value`',
          fr:
              'Les sept membres de style de texte, les conditions, '
              '`Iterable.row`/`.column`, `Responsive.value`',
        ),
        L.same('0'),
      ],
    ],
  ),
  const DocText(
    L(
      ko:
          '분류기인 WindowSizeBreakpoints.resolve는 호출당 3.6 ns라 병목이 될 '
          '일이 없습니다. 그리고 .box는 트리를 얕게 만들지 않습니다. 클립 조건을 '
          '맞춰 비교하면 체인이 3노드, .box가 4노드입니다. Container 자체가 '
          'DecoratedBox와 Padding과 클립을 만드는 위젯이기 때문입니다.',
      en:
          'The classifier, WindowSizeBreakpoints.resolve, costs 3.6 ns per '
          'call, so it is never the bottleneck. And .box does not give you a '
          'shallower tree: compare only forms that clip alike and the chain '
          'is 3 nodes while .box is 4, because Container is itself a widget '
          'that builds a DecoratedBox, a Padding and a clip.',
      ja:
          '分類器である WindowSizeBreakpoints.resolve は 1 呼び出し 3.6 ns なので'
          'ボトルネックになりません。それから .box はツリーを浅くしません。'
          'クリップの条件をそろえて比べるとチェーンが 3 ノード、.box が 4 '
          'ノードです。Container 自体が DecoratedBox と Padding とクリップを作る'
          'ウィジェットだからです。',
      zh:
          '分类器 WindowSizeBreakpoints.resolve 每次调用 3.6 ns，永远不会是瓶颈。'
          '另外 .box 并不会让树更浅：在裁剪条件对齐的前提下比较，链式是 3 个节点，'
          '.box 是 4 个，因为 Container 本身就是一个会构建 DecoratedBox、Padding '
          '和裁剪的 widget。',
      es:
          'El clasificador, WindowSizeBreakpoints.resolve, cuesta 3,6 ns por '
          'llamada, así que nunca es el cuello de botella. Y .box no te da '
          'un árbol más plano: comparando solo formas que recortan igual, la '
          'cadena son 3 nodos y .box son 4, porque Container es en sí mismo '
          'un widget que construye un DecoratedBox, un Padding y un '
          'recorte.',
      fr:
          'Le classificateur, WindowSizeBreakpoints.resolve, coûte 3,6 ns par '
          'appel : il n\'est jamais le goulot d\'étranglement. Et .box ne '
          'donne pas un arbre plus plat : à rognage équivalent, la chaîne '
          'fait 3 nœuds et .box en fait 4, parce que Container est '
          'lui-même un widget qui construit un DecoratedBox, un Padding et '
          'un rognage.',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);

Widget _rebuildRaceDemo(BuildContext context) => LiveDemo(
  code: const L(
    ko:
        'context.windowSize   // 클래스에 의존 -> 가끔 리빌드\n'
        'context.windowWidth  // 너비에 의존   -> 매 프레임',
    en:
        'context.windowSize   // class dependency -> rare rebuilds\n'
        'context.windowWidth  // width dependency -> every frame',
    ja:
        'context.windowSize   // クラス依存 -> まれに再ビルド\n'
        'context.windowWidth  // 幅に依存   -> 毎フレーム',
    zh:
        'context.windowSize   // 依赖类别 -> 很少重建\n'
        'context.windowWidth  // 依赖宽度 -> 每帧都重建',
    es:
        'context.windowSize   // depende de la clase -> pocas veces\n'
        'context.windowWidth  // depende del ancho   -> cada fotograma',
    fr:
        'context.windowSize   // dépend de la classe -> rarement\n'
        'context.windowWidth  // dépend de la largeur -> chaque frame',
  ),
  caption: const L(
    ko:
        '창 가장자리를 끌어 보세요. 오른쪽 숫자는 계속 올라가고, 왼쪽은 '
        '임계값을 넘을 때만 움직입니다. 두 카운터는 const라서 바깥이 '
        '리빌드돼도 억지로 다시 그려지지 않습니다. 그 장치가 없으면 둘이 똑같이 '
        '올라가서, 데모가 보여주려는 차이가 사라집니다.',
    en:
        'Drag the window edge. The right number climbs continuously; the left '
        'one moves only when you cross a breakpoint. Both counters are const, '
        'so a rebuild of the page around them does not drag them along. '
        'Without that they would tick together and the difference this demo '
        'exists to show would disappear.',
    ja:
        'ウィンドウの端をドラッグしてみてください。右の数字は上がり続け、左は'
        'しきい値をまたいだときだけ動きます。どちらのカウンターも const なので、'
        '周囲が再ビルドされても巻き込まれません。これがないと二つが同じように'
        '増えてしまい、このデモが見せたい差がなくなります。',
    zh:
        '拖一下窗口边缘。右边的数字会一直涨，左边只在越过阈值时才动。两个计数器'
        '都是 const，所以外层重建不会把它们拖下水。少了这一点，两边就会一起跳，'
        '这个示例想展示的差别也就没了。',
    es:
        'Arrastra el borde de la ventana. El número de la derecha sube sin '
        'parar; el de la izquierda solo se mueve al cruzar un breakpoint. '
        'Ambos contadores son const, así que una reconstrucción de la página '
        'no los arrastra. Sin eso subirían a la vez y se perdería justo la '
        'diferencia que esta demo quiere enseñar.',
    fr:
        'Faites glisser le bord de la fenêtre. Le nombre de droite grimpe en '
        'continu ; celui de gauche ne bouge qu\'au franchissement d\'un seuil. '
        'Les deux compteurs sont const : une reconstruction de la page autour '
        'd\'eux ne les entraîne pas. Sans cela ils monteraient ensemble et la '
        'différence que cette démo veut montrer disparaîtrait.',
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
    L(
      ko: '1.x에서 2.0으로',
      en: 'From 1.x to 2.0',
      ja: '1.x から 2.0 へ',
      zh: '从 1.x 到 2.0',
      es: 'De 1.x a 2.0',
      fr: 'De 1.x à 2.0',
    ),
    subtitle: L(
      ko:
          '1.x의 세 분기를 2.0의 다섯 클래스로 옮기는 대조표. desktop을 어디로 '
          '보낼지가 가장 틀리기 쉽습니다.',
      en:
          'A table mapping 1.x\'s three branches onto 2.0\'s five classes. Where '
          'desktop goes is the easiest thing to get wrong.',
      ja:
          '1.x の三分岐を 2.0 の五クラスへ移す対照表。desktop をどこへ移すかが'
          '一番間違えやすいところです。',
      zh:
          '把 1.x 的三个分支映射到 2.0 五个类别的对照表。最容易弄错的是 desktop '
          '该放到哪里。',
      es:
          'Una tabla que lleva las tres ramas de 1.x a las cinco clases de 2.0. '
          'Lo más fácil de equivocar es dónde va desktop.',
      fr:
          'Un tableau qui fait passer les trois branches de 1.x aux cinq classes '
          'de 2.0. Le plus facile à rater, c\'est où va desktop.',
    ),
  ),
  const Callout(
    L(
      ko:
          '1.x의 세 버킷은 다섯 클래스에 걸쳐 있었습니다. mobile은 compact, '
          'tablet은 medium과 expanded, desktop은 large와 extraLarge였습니다. '
          '그래서 인자 세 개짜리 호출은 compact: / medium: / large: 로 옮겨야 '
          '하고, 2.0의 캐스케이드가 expanded를 medium에서, extraLarge를 large에서 '
          '채워 1.x와 똑같이 맞춰 줍니다. 1.x가 desktop: 이라고 쓰던 자리에 '
          'expanded: 를 넣으면 840–1199dp 구간에서 동작이 조용히 달라집니다.',
      en:
          '1.x had three buckets spread over five classes: mobile was '
          'compact, tablet was medium AND expanded, desktop was large AND '
          'extraLarge. So a three-argument call translates to compact: / '
          'medium: / large:, and 2.0\'s cascade refills expanded from medium '
          'and extraLarge from large to land exactly where 1.x did. Reach '
          'for expanded: where 1.x said desktop: and behaviour changes '
          'quietly between 840 and 1199dp.',
      ja:
          '1.x の三つのバケットは五つのクラスにまたがっていました。mobile は '
          'compact、tablet は medium と expanded、desktop は large と '
          'extraLarge です。したがって引数三つの呼び出しは compact: / '
          'medium: / large: に移し替え、2.0 のカスケードが expanded を medium '
          'から、extraLarge を large から埋めて 1.x とぴったり一致させます。'
          '1.x が desktop: と書いていた場所に expanded: を入れると、'
          '840–1199dp で挙動が静かに変わります。',
      zh:
          '1.x 的三个桶横跨五个类别：mobile 对应 compact，tablet 同时是 medium '
          '和 expanded，desktop 同时是 large 和 extraLarge。所以三参数调用要改写'
          '成 compact: / medium: / large:，再由 2.0 的回退把 expanded 从 medium、'
          'extraLarge 从 large 补齐，结果与 1.x 完全一致。如果在 1.x 写 desktop: '
          '的地方改用 expanded:，840–1199dp 之间的行为会悄悄变样。',
      es:
          '1.x tenía tres cubos repartidos por cinco clases: mobile era '
          'compact, tablet era medium Y expanded, desktop era large Y '
          'extraLarge. Por eso una llamada de tres argumentos se traduce a '
          'compact: / medium: / large:, y la cascada de 2.0 rellena expanded '
          'desde medium y extraLarge desde large para caer justo donde caía '
          '1.x. Si pones expanded: donde 1.x decía desktop:, el '
          'comportamiento cambia en silencio entre 840 y 1199dp.',
      fr:
          '1.x avait trois seaux répartis sur cinq classes : mobile valait '
          'compact, tablet valait medium ET expanded, desktop valait large '
          'ET extraLarge. Un appel à trois arguments se traduit donc par '
          'compact: / medium: / large:, et la cascade de 2.0 remplit '
          'expanded depuis medium et extraLarge depuis large pour retomber '
          'exactement sur 1.x. Mettez expanded: là où 1.x disait desktop: et '
          'le comportement change discrètement entre 840 et 1199dp.',
    ),
    tone: CalloutTone.warning,
    title: L(
      ko: '한 클래스씩 어긋납니다',
      en: 'Off by one class',
      ja: 'クラス一つ分ずれます',
      zh: '会差一个类别',
      es: 'Desviado por una clase',
      fr: 'Décalé d\'une classe',
    ),
  ),
  const DocTable(
    headers: [L.same('1.x'), L.same('2.0')],
    rows: [
      [L.same('`ScreenSize`'), L.same('`WindowSize`')],
      [L.same('`ResponsiveScope.of(context)`'), L.same('`context.windowSize`')],
      [
        L.same('`ResponsiveScope.dataOf(context)`'),
        L(
          ko:
              '`context.windowSize`와 `context.windowWidth`를 따로 읽으세요. '
              '셋을 한꺼번에 구독하는 것이 2.0이 없앤 과다 구독입니다.',
          en:
              '`context.windowSize` and `context.windowWidth`, read '
              'separately. Subscribing to all three at once is the '
              'over-subscription 2.0 removes.',
          ja:
              '`context.windowSize` と `context.windowWidth` を別々に読んで'
              'ください。三つまとめて購読するのが、2.0 がなくした過剰購読です。',
          zh:
              '分别读 `context.windowSize` 和 `context.windowWidth`。一次性订阅'
              '三者正是 2.0 要去掉的过度订阅。',
          es:
              '`context.windowSize` y `context.windowWidth`, por separado. '
              'Suscribirse a los tres de golpe es la sobre-suscripción que '
              'elimina 2.0.',
          fr:
              '`context.windowSize` et `context.windowWidth`, séparément. '
              'S\'abonner aux trois d\'un coup, c\'est le sur-abonnement que '
              'supprime 2.0.',
        ),
      ],
      [
        L.same('`ResponsiveScope.maybeOf`'),
        L(
          ko: '후속이 없습니다. `context.windowSize`는 null을 돌려주지 않습니다',
          en: 'No successor: `context.windowSize` never returns null',
          ja: '後継はありません。`context.windowSize` は null を返しません',
          zh: '没有后继：`context.windowSize` 不会返回 null',
          es: 'Sin sucesor: `context.windowSize` nunca devuelve null',
          fr:
              'Pas de successeur : `context.windowSize` ne renvoie jamais '
              'null',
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
          ko:
              '가운데 구간이라 한 번 호출로는 안 됩니다. '
              '`size.atLeast(medium) && size.atMost(expanded)`로 분기하세요',
          en:
              'A band, so there\'s no one-call form: branch on '
              '`size.atLeast(medium) && size.atMost(expanded)`',
          ja:
              '中間の帯なので一回の呼び出しでは書けません。'
              '`size.atLeast(medium) && size.atMost(expanded)` で分岐します',
          zh:
              '这是中间的一段区间，没有一次调用的写法：用 '
              '`size.atLeast(medium) && size.atMost(expanded)` 分支',
          es:
              'Es una banda, así que no hay forma de una sola llamada: '
              'bifurca con `size.atLeast(medium) && size.atMost(expanded)`',
          fr:
              'C\'est une bande : pas de forme en un appel. Branchez sur '
              '`size.atLeast(medium) && size.atMost(expanded)`',
        ),
      ],
      [
        L.same('`widget.hideOnTablet()`'),
        L(
          ko:
              '그 구간의 부정이라 서로 떨어진 두 범위가 됩니다: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          en:
              'The negation of that band, so two disjoint ranges: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          ja:
              'その帯の否定なので、離れた二つの範囲になります: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          zh:
              '它是那段区间的取反，于是变成两段不相连的范围：'
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          es:
              'La negación de esa banda, o sea dos rangos disjuntos: '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
          fr:
              'La négation de cette bande, donc deux plages disjointes : '
              '`!(size.atLeast(medium) && size.atMost(expanded))`',
        ),
      ],
      [
        L.same('`@ResponsiveView(breakpoints: […])` / `@BreakpointOverride`'),
        L(
          ko: '삭제했습니다. 스코프 한 곳에서 설정하세요',
          en: 'Removed. Configure it once on the scope',
          ja: '削除しました。スコープ一か所で設定してください',
          zh: '已移除。改在 scope 里设置一次',
          es: 'Eliminado. Configúralo una vez en el scope',
          fr: 'Supprimé. Configurez-le une fois sur le scope',
        ),
      ],
    ],
  ),
  const DocSubheading(
    L(
      ko: '대체 없이 사라진 것',
      en: 'Removed with nothing to replace it',
      ja: '代替なしで削除したもの',
      zh: '直接移除、没有替代的部分',
      es: 'Eliminado sin reemplazo',
      fr: 'Supprimé sans remplacement',
    ),
  ),
  const DocText(
    L(
      ko:
          '0.1.x 시절 API(marginAll, String.text, gap 계열, ifTrue/ifFalse)와 '
          '프레임워크 내장 package:flutter/material.dart 테마 지원입니다. 두 '
          '번째가 까다롭습니다. 2.0에서는 예외도 컴파일 에러도 없이 조용히 폴백 '
          '타이포그래피로 떨어져서, 텍스트가 테마만 잃습니다. 올리기 전에 '
          'flutter pub add material_ui 를 실행하고, 이어서 dart fix --apply '
          '--code=migrate_design_widgets 를 돌리세요.',
      en:
          'The 0.1.x APIs (marginAll, String.text, the gap family, '
          'ifTrue/ifFalse) and theme support for the in-framework '
          'package:flutter/material.dart. The second one is the awkward case: in '
          '2.0 it degrades quietly to fallback typography with no exception and '
          'no compile error, so your text just loses its theme. Before '
          'upgrading, run flutter pub add material_ui and then dart fix --apply '
          '--code=migrate_design_widgets.',
      ja:
          '0.1.x 時代の API（marginAll、String.text、gap 系、ifTrue/ifFalse）と、'
          'フレームワーク同梱の package:flutter/material.dart に対するテーマ'
          'サポートです。やっかいなのは二つ目で、2.0 では例外もコンパイルエラーも'
          '出さずに静かにフォールバックのタイポグラフィへ落ち、テキストが'
          'テーマだけを失います。上げる前に flutter pub add material_ui を実行し、'
          '続けて dart fix --apply --code=migrate_design_widgets を走らせて'
          'ください。',
      zh:
          '包括 0.1.x 时期的 API（marginAll、String.text、gap 系列、'
          'ifTrue/ifFalse），以及对框架自带 package:flutter/material.dart 的主题'
          '支持。第二个比较棘手：在 2.0 里它会悄悄退回默认排版，既不抛异常也不报'
          '编译错误，文本只是丢了主题。升级前先执行 flutter pub add material_ui，'
          '再跑 dart fix --apply --code=migrate_design_widgets。',
      es:
          'Las APIs de 0.1.x (marginAll, String.text, la familia gap, '
          'ifTrue/ifFalse) y el soporte de tema para el '
          'package:flutter/material.dart del framework. El segundo es el caso '
          'incómodo: en 2.0 degrada en silencio a la tipografía de respaldo, sin '
          'excepción ni error de compilación, así que tu texto simplemente '
          'pierde el tema. Antes de actualizar, ejecuta flutter pub add '
          'material_ui y luego dart fix --apply '
          '--code=migrate_design_widgets.',
      fr:
          'Les API de 0.1.x (marginAll, String.text, la famille gap, '
          'ifTrue/ifFalse) et la prise en charge du thème pour le '
          'package:flutter/material.dart du framework. Le second cas est le plus '
          'gênant : en 2.0 il bascule silencieusement sur la typographie de '
          'repli, sans exception ni erreur de compilation, et votre texte perd '
          'simplement son thème. Avant de migrer, lancez flutter pub add '
          'material_ui puis dart fix --apply --code=migrate_design_widgets.',
    ),
  ),
  const Callout(
    L(
      ko:
          '위 표는 test/responsive/migration_equivalence_test.dart가 검증합니다. '
          '1.1.0의 폴백 체인과 플래그 정의를 소스에서 그대로 옮겨 적고, 모든 행을 '
          '다섯 클래스에서 대조합니다. 등가성 주장은 빌드를 깨뜨리지 않으면서 '
          '레이아웃만 조용히 바꾸는 유일한 종류의 문서 오류라, 문장으로만 적어두지 '
          '않았습니다.',
      en:
          'The table above is checked by '
          'test/responsive/migration_equivalence_test.dart, which transcribes '
          '1.1.0\'s fallback chain and flag definitions from its source and '
          'verifies every row at all five classes. An equivalence claim is the '
          'one kind of documentation error that changes a layout without '
          'breaking a build, so it is not left as prose alone.',
      ja:
          '上の表は test/responsive/migration_equivalence_test.dart が検証して'
          'います。1.1.0 のフォールバック連鎖とフラグ定義をソースからそのまま'
          '書き写し、全行を五つのクラスで突き合わせます。等価性の主張は、ビルドを'
          '壊さずにレイアウトだけを静かに変えてしまう唯一の種類のドキュメント誤り'
          'なので、文章だけにはしていません。',
      zh:
          '上面这张表由 test/responsive/migration_equivalence_test.dart 验证。'
          '它把 1.1.0 的回退链和标志定义从源码原样抄过来，并在五个类别上逐行'
          '核对。等价性断言是唯一一种不会让构建失败、却会悄悄改变布局的文档错误，'
          '所以没有只写成文字。',
      es:
          'La tabla de arriba la comprueba '
          'test/responsive/migration_equivalence_test.dart, que transcribe la '
          'cadena de respaldo y las definiciones de flags de 1.1.0 desde su '
          'código y verifica cada fila en las cinco clases. Una afirmación de '
          'equivalencia es el único tipo de error de documentación que cambia un '
          'layout sin romper la compilación, así que no se deja solo en prosa.',
      fr:
          'Le tableau ci-dessus est vérifié par '
          'test/responsive/migration_equivalence_test.dart, qui recopie la '
          'chaîne de repli et les définitions de drapeaux de 1.1.0 depuis son '
          'code et contrôle chaque ligne sur les cinq classes. Une affirmation '
          'd\'équivalence est le seul type d\'erreur de documentation qui '
          'modifie une mise en page sans casser le build : elle ne reste donc '
          'pas seulement à l\'état de prose.',
    ),
    tone: CalloutTone.measured,
    title: L(
      ko: '이 표를 검증하는 테스트',
      en: 'The test that checks this table',
      ja: 'この表を検証しているテスト',
      zh: '验证这张表的测试',
      es: 'La prueba que comprueba esta tabla',
      fr: 'Le test qui vérifie ce tableau',
    ),
  ),
].column(crossAxisAlignment: CrossAxisAlignment.start);
