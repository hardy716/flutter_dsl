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

  void _toggleLocale() => setState(() => _locale = _locale.other);

  ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2C5FD4),
      brightness: brightness,
    ),
    useMaterial3: true,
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
    home: DocsHome(onToggleTheme: _toggleTheme, onToggleLocale: _toggleLocale),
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
    required this.onToggleLocale,
  });

  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLocale;

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) =>
      _DocsScaffold(
        size: size,
        onToggleTheme: onToggleTheme,
        onToggleLocale: onToggleLocale,
      );
}

class _DocsScaffold extends StatefulWidget {
  const _DocsScaffold({
    required this.size,
    required this.onToggleTheme,
    required this.onToggleLocale,
  });

  final WindowSize size;
  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLocale;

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
          TextButton(
            onPressed: widget.onToggleLocale,
            child: Text(
              DocLocale.of(context).other.short,
              style: const TextStyle(
                fontFamily: codeFont,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: const L('테마 전환', 'Toggle theme')(context),
            onPressed: widget.onToggleTheme,
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          IconButton(
            tooltip: const L('API 레퍼런스', 'API reference')(context),
            onPressed: () => _openApiReference(context),
            icon: const Icon(Icons.menu_book_outlined),
          ),
          const Spacing(w: 8),
        ],
      ),
      body: Row(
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
            child: Scrollbar(
              controller: _scroll,
              child:
                  SingleChildScrollView(
                    controller: _scroll,
                    child: Center(
                      child: ConstrainedBox(
                        // Prose is unreadable past about 80 characters, whatever
                        // the window does.
                        constraints: const BoxConstraints(maxWidth: 820),
                        child: [
                          const PreReleaseBanner(),
                          _Breadcrumb(section: section),
                          section.build(context),
                          const Spacing(h: 24),
                          _SectionPager(index: _index, onSelect: _go),
                          const Spacing(h: 48),
                          const _Footer(),
                        ].column(crossAxisAlignment: CrossAxisAlignment.start),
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
          ),
        ],
      ),
    );
  }
}

void _openApiReference(BuildContext context) {
  // Served alongside this app by Firebase Hosting at /api/.
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(const L('API 레퍼런스', 'API reference')(dialogContext)),
      content:
          [
            const L(
              'dart doc으로 생성된 전체 공개 API 문서는 /api/ 에 있습니다.',
              'The full generated reference for every public element is at '
                  '/api/.',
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
          child: Text(const L('닫기', 'Close')(dialogContext)),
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

/// 2단의 한 줄. 왼쪽 선이 그룹에 매달려 있음을 보입니다.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
          children: [
            Container(
              width: 2,
              height: 32,
              margin: const EdgeInsets.only(left: 17, right: 12),
              color: isSelected ? scheme.primary : scheme.outlineVariant,
            ),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.3,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? scheme.primary : scheme.onSurface,
                ),
              ),
            ),
          ],
        )
        .paddingOnly(right: 10)
        .box(
          color: isSelected
              ? scheme.primary.withValues(alpha: 0.10)
              : Colors.transparent,
          radius: 8,
        )
        .onTap(onTap);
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
    final hasPrev = index > 0;
    final hasNext = index < docSections.length - 1;
    return Row(
      children: [
        if (hasPrev)
          OutlinedButton.icon(
            onPressed: () => onSelect(index - 1),
            icon: const Icon(Icons.arrow_back, size: 16),
            label: Text(docSections[index - 1].label(context)),
          ),
        const Spacer(),
        if (hasNext)
          FilledButton.icon(
            onPressed: () => onSelect(index + 1),
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: Text(docSections[index + 1].label(context)),
          ),
      ],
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
        '이 문서의 모든 수치는 저장소의 테스트와 벤치마크에서 측정된 값입니다. '
            '프레임 시간은 JIT·헤드리스·래스터 제외 조건이므로 절대값보다 비율을 보세요.',
        'Every figure on this site is measured by a test or a benchmark in the '
            'repository. The frame-time numbers are JIT, headless and exclude '
            'raster, so read the ratios rather than the absolutes.',
      )(context).bodySmall(context).textColor(muted).lineHeight(1.6),
      const Spacing(h: 12),
      const L(
        '이 페이지 자체가 flutter_dsl로 만들어졌습니다 — 내비게이션이 접히는 방식, '
            '데모가 배치되는 방식, 본문 타이포까지.',
        'This page is built with flutter_dsl — how the navigation collapses, '
            'how the demos lay themselves out, and the prose typography too.',
      )(context).bodySmall(context).textColor(muted).italic(),
    ].column(crossAxisAlignment: CrossAxisAlignment.start);
  }
}
