// flutter_dsl 2.0 공식 문서 / official documentation.
//
// Flutter로 만들어 웹으로 빌드했고, 문서가 설명하는 패키지를 의존성으로 씁니다.
// 좌측 내비게이션이 상주할지 드로어로 접힐지, 각 데모의 코드와 결과가 나란히 놓일지
// 위아래로 쌓일지 — 전부 flutter_dsl이 결정합니다. 설명이 아니라 실행 결과입니다.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';
import 'l10n.dart';
import 'sections.dart';
import 'sections_api.dart';

void main() {
  registerCatalogSamples();
  runApp(const DocsApp());
}

class DocsApp extends StatefulWidget {
  const DocsApp({super.key});

  @override
  State<DocsApp> createState() => _DocsAppState();
}

class _DocsAppState extends State<DocsApp> {
  ThemeMode _mode = ThemeMode.system;
  AppLocale _locale = AppLocale.ko;

  void _toggleTheme() => setState(() {
    _mode = switch (_mode) {
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.light,
    };
  });

  void _setLocale(AppLocale locale) => setState(() => _locale = locale);

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2C5FD4),
      brightness: brightness,
    ),
    useMaterial3: true,
    // Typography picks a family per platform: Roboto on Android,
    // .AppleSystemUIFont on macOS, Segoe UI on Windows. Every width measured
    // on this page — the 820px column, the sidebar labels, the pager buttons
    // — was checked against Roboto alone, so on the other two the layout was
    // untested. Pinning the platform here, with the faces bundled in
    // pubspec.yaml, makes what the tests measure the thing readers get.
    typography: Typography.material2021(platform: TargetPlatform.android),
    fontFamily: 'Roboto',
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'flutter_dsl 2.0',
    debugShowCheckedModeBanner: false,
    themeMode: _mode,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    // Wrapped once, near the root: the single source of truth for breakpoints,
    // design tokens and language for everything below, this page included.
    builder: (context, child) => DocLocale(
      locale: _locale,
      child: DesignTokensScope(
        tokens: const DesignTokens(),
        child: ResponsiveScope(child: child!),
      ),
    ),
    home: DocsHome(
      onToggleTheme: _toggleTheme,
      locale: _locale,
      onPickLocale: _setLocale,
    ),
  );
}

/// The documentation shell.
///
/// A [ResponsiveStatelessWidget], so the class arrives as an argument instead
/// of being looked up — and the page below branches on it exactly once, here.
@ResponsiveView()
class DocsHome extends ResponsiveStatelessWidget {
  const DocsHome({
    super.key,
    required this.onToggleTheme,
    required this.locale,
    required this.onPickLocale,
  });

  final VoidCallback onToggleTheme;
  final AppLocale locale;
  final ValueChanged<AppLocale> onPickLocale;

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) =>
      _DocsScaffold(
        size: size,
        onToggleTheme: onToggleTheme,
        locale: locale,
        onPickLocale: onPickLocale,
      );
}

class _DocsScaffold extends StatefulWidget {
  const _DocsScaffold({
    required this.size,
    required this.onToggleTheme,
    required this.locale,
    required this.onPickLocale,
  });

  final WindowSize size;
  final VoidCallback onToggleTheme;
  final AppLocale locale;
  final ValueChanged<AppLocale> onPickLocale;

  @override
  State<_DocsScaffold> createState() => _DocsScaffoldState();
}

class _DocsScaffoldState extends State<_DocsScaffold> {
  int _index = 0;
  final _scroll = ScrollController();

  /// 펼쳐져 있는 그룹들.
  ///
  /// 사이드바가 아니라 여기에 두는 이유: 상주 사이드바와 드로어는 서로 다른
  /// 두 개의 _SidebarNav 인스턴스입니다. 상태를 위젯 안에 두면 창을 넓혔을 때
  /// 열어둔 그룹이 사라집니다.
  late final Set<String> _expanded = {groupOf(docSections[_index]).id};

  void _go(int i) {
    setState(() {
      _index = i;
      // 보고 있는 섹션이 접힌 그룹 안에 있으면 지금 어디에 있는지 알 수 없습니다.
      _expanded.add(groupOf(docSections[i]).id);
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  void _toggleGroup(String id) => setState(() {
    if (!_expanded.remove(id)) _expanded.add(id);
  });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final section = docSections[_index];

    // From `expanded` up the sidebar stays on screen; below that it becomes a
    // drawer. One decision, made with the same API the page documents.
    final sidebarIsPermanent = widget.size.atLeast(WindowSize.expanded);

    return Scaffold(
      drawer: sidebarIsPermanent
          ? null
          : Drawer(
              child: SafeArea(
                child: _SidebarNav(
                  index: _index,
                  expanded: _expanded,
                  onToggleGroup: _toggleGroup,
                  onSelect: (i) {
                    Navigator.of(context).pop();
                    _go(i);
                  },
                ),
              ),
            ),
      appBar: AppBar(
        title: Row(
          // The app bar at 400dp has a menu button, a live class chip and
          // three icon buttons competing with the title. Measured: the title
          // row overflowed by 57px before `mainAxisSize.min` and before the
          // version badge learned to step aside.
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: 'flutter_dsl'
                  .titleMedium(context)
                  .fontWeight(FontWeight.w700),
            ),
            // The badge is the first thing to go on a narrow window: the name
            // identifies the page, the version is a detail.
            [
                  const Spacing(w: 8),
                  Text(
                    '2.0.0',
                    style: TextStyle(
                      fontFamily: codeFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ).box(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    color: scheme.primaryContainer,
                    radius: 5,
                  ),
                ]
                .row(mainAxisSize: MainAxisSize.min)
                .visibleFrom(WindowSize.medium),
          ],
        ),
        actions: [
          // The window class, live — the one readout that is useful on every
          // page, so it stays even at 400dp. Measured below: with the
          // language button added the app bar still fits there.
          const WindowClassChip(),
          const Spacing(w: 4),
          _LanguagePicker(current: widget.locale, onPick: widget.onPickLocale),
          IconButton(
            tooltip: const L(
              ko: '밝게/어둡게',
              en: 'Light or dark',
              ja: 'ライト／ダーク',
              zh: '浅色/深色',
              es: 'Claro u oscuro',
              fr: 'Clair ou sombre',
            )(context),
            onPressed: widget.onToggleTheme,
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          IconButton(
            tooltip: const L(
              ko: 'API 레퍼런스',
              en: 'API reference',
              ja: 'API リファレンス',
              zh: 'API 参考',
              es: 'Referencia de la API',
              fr: 'Référence de l\'API',
            )(context),
            onPressed: () => _openApiReference(context),
            icon: const Icon(Icons.menu_book_outlined),
          ),
          const Spacing(w: 8),
        ],
      ),
      body: Row(
        // Row 의 기본 crossAxisAlignment 는 center 입니다. Expanded 는 가로축만
        // 맡으므로, 이게 빠져 있으면 세로로는 느슨한 제약이 내려가 스크롤 뷰가
        // 자기 내용 높이만큼 줄어든 뒤 가운데에 놓입니다. 긴 섹션은 뷰포트를
        // 다 채워 위에서 시작하고 짧은 섹션은 떠 있게 되어, 페이지를 옮길
        // 때마다 글의 시작 높이가 달라졌습니다. 실측: 900dp 높이에서 sizing
        // 섹션의 스크롤 뷰가 top=137 h=682, install 은 top=56 h=844.
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // `visibleFrom` would also work here, but the sidebar must not be
          // built at all on narrow windows — it lives in the drawer instead.
          if (sidebarIsPermanent)
            SizedBox(
              width: widget.size.atLeast(WindowSize.large) ? 272 : 232,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: _SidebarNav(
                  index: _index,
                  expanded: _expanded,
                  onToggleGroup: _toggleGroup,
                  onSelect: _go,
                ),
              ),
            ),
          Expanded(
            // No explicit Scrollbar here. On desktop — which includes
            // desktop web — MaterialScrollBehavior already wraps every
            // vertical scrollable in one, so adding our own produced two
            // bars side by side on the right. Measured: 3 Scrollbar widgets
            // for 3 Scrollables on macOS against 1 on Android, where the
            // behavior adds none and the extra one was ours.
            child:
                SingleChildScrollView(
                  controller: _scroll,
                  // 가운데가 아니라 왼쪽입니다. 사이드바가 왼쪽에 붙어
                  // 있는데 본문까지 남은 영역의 한가운데로 보내면, 1600dp
                  // 에서 본문 좌우로 254px 씩 똑같이 비면서 페이지 전체가
                  // 오른쪽으로 쏠려 보입니다. 문서 사이트는 보통 사이드바
                  // 바로 옆에서 본문이 시작하고, 남는 폭은 오른쪽에 둡니다.
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: ConstrainedBox(
                      // Prose is unreadable past about 80 characters, whatever
                      // the window does.
                      constraints: const BoxConstraints(maxWidth: 820),
                      // Flutter paints text onto a canvas on the web, so a
                      // plain Text has nothing for the browser to select.
                      // Without this the whole page was unselectable and
                      // uncopyable, which for documentation is close to
                      // broken. Only the body is wrapped: a drag over the
                      // navigation should not start selecting its labels.
                      child: SelectionArea(
                        child: [
                          _Breadcrumb(section: section),
                          section.build(context),
                          const Spacing(h: 24),
                          _SectionPager(index: _index, onSelect: _go),
                          const Spacing(h: 48),
                          const _Footer(),
                        ].column(crossAxisAlignment: CrossAxisAlignment.start),
                      ),
                    ),
                  ),
                ).paddingSymmetric(
                  // Breathing room scales with the window.
                  horizontal: Responsive.value<double>(
                    context,
                    compact: 16,
                    medium: 24,
                    expanded: 32,
                    large: 40,
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

/// 언어 선택.
///
/// 두 언어일 때는 버튼 하나로 번갈아 눌렀지만, 여섯이면 그 방식으로는 원하는
/// 언어까지 최대 다섯 번을 눌러야 합니다. 목록에서 고르는 쪽으로 바꿨습니다.
/// 각 언어 이름은 그 언어로 적혀 있습니다.
class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({required this.current, required this.onPick});

  final AppLocale current;
  final ValueChanged<AppLocale> onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<AppLocale>(
      tooltip: const L(
        ko: '언어',
        en: 'Language',
        ja: '言語',
        zh: '语言',
        es: 'Idioma',
        fr: 'Langue',
      )(context),
      initialValue: current,
      onSelected: onPick,
      position: PopupMenuPosition.under,
      itemBuilder: (context) => [
        for (final locale in AppLocale.values)
          PopupMenuItem(
            value: locale,
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: locale == current
                      ? Icon(Icons.check, size: 16, color: scheme.primary)
                      : null,
                ),
                Text(
                  locale.label,
                  style: TextStyle(
                    fontWeight: locale == current
                        ? FontWeight.w700
                        : FontWeight.w400,
                    color: locale == current ? scheme.primary : null,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.language, size: 18, color: scheme.onSurfaceVariant),
          const Spacing(w: 5),
          Text(
            current.short,
            style: TextStyle(
              fontFamily: codeFont,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: 8, vertical: 10),
    );
  }
}

void _openApiReference(BuildContext context) {
  // Served alongside this app by Firebase Hosting at /api/.
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        const L(
          ko: 'API 레퍼런스',
          en: 'API reference',
          ja: 'API リファレンス',
          zh: 'API 参考',
          es: 'Referencia de la API',
          fr: 'Référence de l\'API',
        )(dialogContext),
      ),
      content:
          [
            const L(
              ko: '공개 API 전체를 dart doc으로 뽑은 문서가 /api/ 에 있습니다.',
              en:
                  'The full dart doc reference for every public element lives '
                  'at /api/.',
              ja: '公開 API 全体の dart doc リファレンスは /api/ にあります。',
              zh: '所有公开 API 的 dart doc 参考文档位于 /api/。',
              es:
                  'La referencia completa de dart doc para todo elemento '
                  'público está en /api/.',
              fr:
                  'La référence dart doc complète de tous les éléments '
                  'publics se trouve dans /api/.',
            )(dialogContext).bodyMedium(dialogContext),
            const Spacing(h: 8),
            const SelectableText(
              '/api/',
              style: TextStyle(
                fontFamily: codeFont,
                fontWeight: FontWeight.w700,
              ),
            ),
          ].column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
          ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(
            const L(
              ko: '닫기',
              en: 'Close',
              ja: '閉じる',
              zh: '关闭',
              es: 'Cerrar',
              fr: 'Fermer',
            )(dialogContext),
          ),
        ),
      ],
    ),
  );
}

/// 접히는 2단 내비게이션.
///
/// 1단은 그룹이고, 누르면 열리고 닫힙니다. 처음에는 보고 있는 섹션의 그룹만
/// 열려 있습니다 — 열다섯 줄을 한 번에 세우면 1단 목록과 다를 게 없습니다.
/// 연 그룹은 다른 그룹을 열어도 닫히지 않습니다: 두 그룹을 오가며 읽는 것이
/// 문서에서는 흔한 일이고, 아코디언은 그때마다 방금 연 것을 닫아버립니다.
class _SidebarNav extends StatelessWidget {
  const _SidebarNav({
    required this.index,
    required this.expanded,
    required this.onSelect,
    required this.onToggleGroup,
  });

  final int index;
  final Set<String> expanded;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onToggleGroup;

  @override
  Widget build(BuildContext context) {
    final selected = docSections[index];

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
      children: [
        for (final group in docGroups)
          _NavGroup(
            group: group,
            isOpen: expanded.contains(group.id),
            selected: selected,
            onToggle: () => onToggleGroup(group.id),
            onSelect: (section) => onSelect(docSections.indexOf(section)),
          ),
      ],
    );
  }
}

/// 한 그룹: 누를 수 있는 머리줄과, 접히는 섹션들.
class _NavGroup extends StatelessWidget {
  const _NavGroup({
    required this.group,
    required this.isOpen,
    required this.selected,
    required this.onToggle,
    required this.onSelect,
  });

  final DocGroup group;
  final bool isOpen;
  final DocSection selected;
  final VoidCallback onToggle;
  final ValueChanged<DocSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final holdsSelection = group.sections.contains(selected);
    // 닫힌 그룹이 현재 섹션을 품고 있으면, 그 사실이 머리줄에 보여야 합니다.
    final accent = holdsSelection ? scheme.primary : scheme.onSurfaceVariant;

    final header =
        Row(
              children: [
                Icon(group.icon, size: 17, color: accent),
                const Spacing(w: 10),
                Expanded(
                  child: group
                      .label(context)
                      .labelLarge(context)
                      .fontWeight(FontWeight.w700)
                      .textColor(accent),
                ),
                AnimatedRotation(
                  turns: isOpen ? 0.25 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(Icons.chevron_right, size: 18, color: accent),
                ),
              ],
            )
            .paddingSymmetric(horizontal: 10, vertical: 9)
            .box(
              color: holdsSelection && !isOpen
                  ? scheme.primary.withValues(alpha: 0.08)
                  : Colors.transparent,
              radius: 8,
            )
            .onTap(onToggle);

    final children = [
      for (final section in group.sections)
        _NavItem(
          id: section.id,
          label: section.label(context),
          isSelected: section == selected,
          onTap: () => onSelect(section),
        ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch);

    return [
      header,
      // 높이 0 으로 접습니다. `if (isOpen)` 로 통째로 빼면 애니메이션 없이
      // 툭 사라집니다. 접힌 항목은 여전히 빌드되어 있으므로 — 그래야 다시 펼칠
      // 때 부드럽습니다 — 탭과 스크린 리더에서 명시적으로 빼냅니다. 보이지
      // 않는 링크를 읽어주는 내비게이션은 1단보다 나쁩니다.
      ClipRect(
        key: ValueKey('nav-body-${group.id}'),
        child: AnimatedAlign(
          alignment: Alignment.topCenter,
          heightFactor: isOpen ? 1 : 0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          child: ExcludeSemantics(
            excluding: !isOpen,
            child: IgnorePointer(ignoring: !isOpen, child: children),
          ),
        ),
      ),
    ].column(crossAxisAlignment: CrossAxisAlignment.stretch);
  }
}

/// 2단의 한 줄.
///
/// 왼쪽 세로선은 그룹 머리줄의 아이콘 바로 아래에 서서, 이 줄이 그 그룹에
/// 매달려 있다는 것을 보입니다. 선택된 항목은 선과 글자가 함께 primary 로
/// 바뀌고 옅은 배경이 깔립니다.
///
/// 선은 Stack 안의 Positioned 입니다. 형제 Container 에 고정 높이를 주던
/// 버전은 라벨이 두 줄로 접히는 언어에서 ('Instalación y configuración' 은
/// 좁은 드로어에서 두 줄입니다) 글자보다 짧아졌습니다. top 과 bottom 을 함께
/// 주면 Stack 의 높이, 즉 글자 블록의 높이를 그대로 따라갑니다. 한쪽만 있는
/// 테두리로는 이걸 못 합니다. 둥근 모서리와 같이 쓸 수 없기 때문입니다.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.id,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  /// 테스트가 선과 줄을 찾을 때 쓰는 키의 바탕.
  final String id;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rule = isSelected ? scheme.primary : scheme.outlineVariant;

    return Stack(
      key: ValueKey('nav-item-$id'),
      children: [
        Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.35,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                color: isSelected ? scheme.primary : scheme.onSurface,
              ),
            )
            .paddingSymmetric(horizontal: 12, vertical: 8)
            .box(
              color: isSelected
                  ? scheme.primary.withValues(alpha: 0.10)
                  : Colors.transparent,
              radius: 8,
            )
            .paddingOnly(left: 29, top: 1, bottom: 1),
        Positioned(
          // 그룹 아이콘의 중심과 같은 x. 아이콘은 머리줄 안쪽 여백 10 에서
          // 시작하는 17px 짜리이므로 중심이 18.5 입니다.
          left: 17,
          top: 0,
          bottom: 0,
          width: 2,
          child: ColoredBox(key: ValueKey('nav-rule-$id'), color: rule),
        ),
      ],
    ).onTap(onTap);
  }
}

/// 현재 위치: 그룹 › 섹션. 2단 구조가 본문에서도 보이게 합니다.
class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb({required this.section});

  final DocSection section;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final group = groupOf(section);
    return Row(
      children: [
        Icon(group.icon, size: 13, color: scheme.onSurfaceVariant),
        const Spacing(w: 6),
        group
            .label(context)
            .labelSmall(context)
            .textColor(scheme.onSurfaceVariant),
        const Spacing(w: 6),
        '›'.labelSmall(context).textColor(scheme.outline),
        const Spacing(w: 6),
        section
            .label(context)
            .labelSmall(context)
            .fontWeight(FontWeight.w700)
            .textColor(scheme.onSurfaceVariant),
      ],
    ).paddingOnly(top: 20);
  }
}

/// Previous / next, so the page can be read straight through.
class _SectionPager extends StatelessWidget {
  const _SectionPager({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final prev = index > 0 ? docSections[index - 1] : null;
    final next = index < docSections.length - 1 ? docSections[index + 1] : null;

    // 라벨은 언어마다 길이가 크게 다릅니다. '설치와 설정'은 들어가지만
    // 'Instalación y configuración'은 400dp 에서 두 버튼을 나란히 놓을 수
    // 없습니다. 측정해서 알았습니다 — 스페인어에서 76px 넘쳤습니다.
    Widget label(DocSection section) => Text(
      section.label(context),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    Widget back() => OutlinedButton.icon(
      onPressed: () => onSelect(index - 1),
      icon: const Icon(Icons.arrow_back, size: 16),
      label: label(prev!),
    );
    Widget forward() => FilledButton.icon(
      onPressed: () => onSelect(index + 1),
      icon: const Icon(Icons.arrow_forward, size: 16),
      label: label(next!),
    );

    return Responsive.widget(
      context,
      // 좁은 창에서는 세로로 쌓고 폭을 꽉 채웁니다. 나란히 놓으면 어느
      // 언어에서는 라벨이 두세 글자만 남습니다.
      compact: () => [
        if (prev != null) back(),
        if (next != null) forward(),
      ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8),
      medium: () => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: prev != null ? back() : const SizedBox.shrink()),
          const Spacing(w: 12),
          Flexible(child: next != null ? forward() : const SizedBox.shrink()),
        ],
      ),
    ).paddingOnly(top: 16);
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return [
      Divider(color: Theme.of(context).colorScheme.outlineVariant),
      const Spacing(h: 12),
      'flutter_dsl 2.0.0 · Flutter 3.47+ / Dart 3.13+'
          .bodySmall(context)
          .textColor(muted),
      const Spacing(h: 4),
      const L(
        ko:
            '여기 나오는 숫자는 모두 저장소의 테스트와 벤치마크에서 실제로 잰 값입니다. '
            '프레임 시간은 JIT 상태에 헤드리스이고 래스터가 빠져 있으니, 절대값보다 '
            '비율을 보세요.',
        en:
            'Every number on this site comes from a test or a benchmark in the '
            'repository. The frame timings are JIT, headless and exclude '
            'raster, so read the ratios rather than the absolute values.',
        ja:
            'ここに出てくる数値はすべて、リポジトリのテストとベンチマークで実測した'
            'ものです。フレーム時間は JIT・ヘッドレスでラスタを含まないため、'
            '絶対値ではなく比率を見てください。',
        zh:
            '本站的每个数字都来自仓库里的测试或基准测试。帧耗时是 JIT、无头且不含'
            '光栅化的结果，所以请看比值，而不是绝对值。',
        es:
            'Cada cifra de este sitio sale de una prueba o un benchmark del '
            'repositorio. Los tiempos de fotograma son JIT, sin interfaz y sin '
            'rasterizado, así que fíjate en las proporciones y no en los '
            'valores absolutos.',
        fr:
            'Chaque chiffre de ce site provient d\'un test ou d\'un benchmark '
            'du dépôt. Les temps de frame sont mesurés en JIT, sans affichage '
            'et hors rastérisation : regardez les rapports plutôt que les '
            'valeurs absolues.',
      )(context).bodySmall(context).textColor(muted).lineHeight(1.6),
      const Spacing(h: 12),
      const L(
        ko:
            '이 페이지도 flutter_dsl로 만들었습니다. 내비게이션이 접히는 것도, 데모가 '
            '자리를 잡는 것도, 본문 타이포도 전부 그렇습니다.',
        en:
            'This page is built with flutter_dsl too: the collapsing '
            'navigation, the way the demos arrange themselves, the prose '
            'typography.',
        ja:
            'このページ自体も flutter_dsl で作っています。たたまれるナビゲーションも、'
            'デモの並び方も、本文のタイポグラフィもそうです。',
        zh:
            '这个页面本身也是用 flutter_dsl 写的：会折叠的导航、示例的排布方式，'
            '还有正文的排版。',
        es:
            'Esta página también está hecha con flutter_dsl: la navegación '
            'plegable, cómo se colocan las demos, la tipografía del texto.',
        fr:
            'Cette page est elle aussi faite avec flutter_dsl : la navigation '
            'qui se replie, la disposition des démos, la typographie du texte.',
      )(context).bodySmall(context).textColor(muted).italic(),
    ].column(crossAxisAlignment: CrossAxisAlignment.start);
  }
}
