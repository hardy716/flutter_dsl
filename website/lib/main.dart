// flutter_dsl 2.0 공식 문서.
//
// Flutter로 만들어 웹으로 빌드했고, 문서가 설명하는 패키지를 의존성으로 씁니다.
// 좌측 내비게이션이 상주할지 드로어로 접힐지, 각 데모의 코드와 결과가 나란히 놓일지
// 위아래로 쌓일지 — 전부 flutter_dsl이 결정합니다. 설명이 아니라 실행 결과입니다.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'doc_widgets.dart';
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
    // Wrapped once, near the root: the single source of truth for breakpoints
    // and design tokens for everything below, this page included.
    builder: (context, child) => DesignTokensScope(
      tokens: const DesignTokens(),
      child: ResponsiveScope(child: child!),
    ),
    home: DocsHome(onToggleTheme: _toggleTheme),
  );
}

/// The documentation shell.
///
/// A [ResponsiveStatelessWidget], so the class arrives as an argument instead
/// of being looked up — and the page below branches on it exactly once, here.
@ResponsiveView()
class DocsHome extends ResponsiveStatelessWidget {
  const DocsHome({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) =>
      _DocsScaffold(size: size, onToggleTheme: onToggleTheme);
}

class _DocsScaffold extends StatefulWidget {
  const _DocsScaffold({required this.size, required this.onToggleTheme});

  final WindowSize size;
  final VoidCallback onToggleTheme;

  @override
  State<_DocsScaffold> createState() => _DocsScaffoldState();
}

class _DocsScaffoldState extends State<_DocsScaffold> {
  int _index = 0;
  final _scroll = ScrollController();

  void _go(int i) {
    setState(() => _index = i);
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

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

    final nav = _SidebarNav(index: _index, onSelect: _go);

    return Scaffold(
      drawer: sidebarIsPermanent
          ? null
          : Drawer(
              child: SafeArea(
                child: _SidebarNav(
                  index: _index,
                  onSelect: (i) {
                    Navigator.of(context).pop();
                    _go(i);
                  },
                ),
              ),
            ),
      appBar: AppBar(
        title: Row(
          // The app bar at 400dp has a menu button, a live class chip and two
          // icon buttons competing with the title. Measured: the title row
          // overflowed by 57px before `mainAxisSize.min` and before the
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
          // The window class, live, in the app bar — the one readout that is
          // useful on every page.
          const WindowClassChip(),
          const Spacing(w: 8),
          IconButton(
            tooltip: '테마 전환',
            onPressed: widget.onToggleTheme,
            icon: const Icon(Icons.brightness_6_outlined),
          ),
          IconButton(
            tooltip: 'API 레퍼런스',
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
              width: widget.size.atLeast(WindowSize.large) ? 260 : 220,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    right: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                child: nav,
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
                          section.build(context),
                          const Spacing(h: 24),
                          _SectionPager(index: _index, onSelect: _go),
                          const Spacing(h: 48),
                          const _Footer(),
                        ].column(crossAxisAlignment: CrossAxisAlignment.start),
                      ),
                    ),
                  ).paddingSymmetric(
                    // Breathing room scales with the window, from the tokens.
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
      title: const Text('API 레퍼런스'),
      content:
          [
            'dart doc으로 생성된 전체 공개 API 문서는 /api/ 에 있습니다.'.bodyMedium(
              dialogContext,
            ),
            const Spacing(h: 8),
            SelectableText(
              '/api/',
              style: const TextStyle(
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
          child: const Text('닫기'),
        ),
      ],
    ),
  );
}

/// The section list. Shared by the permanent sidebar and the drawer.
class _SidebarNav extends StatelessWidget {
  const _SidebarNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      children: [
        for (final (i, s) in docSections.indexed)
          ListTile(
            dense: true,
            selected: i == index,
            selectedTileColor: scheme.primaryContainer.withValues(alpha: .5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            leading: Icon(s.icon, size: 18),
            title: Text(
              s.label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: i == index ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            onTap: () => onSelect(i),
          ),
      ],
    );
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
            label: Text(docSections[index - 1].label),
          ),
        const Spacer(),
        if (hasNext)
          FilledButton.icon(
            onPressed: () => onSelect(index + 1),
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: Text(docSections[index + 1].label),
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
      ('이 문서의 모든 수치는 저장소의 테스트와 벤치마크에서 측정된 값입니다. '
              '프레임 시간은 JIT·헤드리스·래스터 제외 조건이므로 절대값보다 비율을 보세요.')
          .bodySmall(context)
          .textColor(muted)
          .lineHeight(1.6),
      const Spacing(h: 12),
      ('이 페이지 자체가 flutter_dsl로 만들어졌습니다 — 내비게이션이 접히는 방식, '
              '데모가 배치되는 방식, 본문 타이포까지.')
          .bodySmall(context)
          .textColor(muted)
          .italic(),
    ].column(crossAxisAlignment: CrossAxisAlignment.start);
  }
}
