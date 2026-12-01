// flutter_dsl • Core API showcase.
//
// Five tabs (Responsive / Styling / Text / Conditional / Layout) each
// demonstrate a category of Core APIs with a live widget + the code that
// produced it. Resize the window to see responsive features react; toggle the
// switches on the Conditional tab to exercise transform-based helpers.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_dsl/flutter_dsl.dart';

void main() {
  _registerShowcaseComponents();
  runApp(const FlutterDslShowcase());
}

// Pairs with `@DesignSystemComponent`: registering components makes them
// enumerable at runtime (e.g. to render an in-app gallery) — no codegen.
void _registerShowcaseComponents() {
  DesignSystemCatalog.register(
    name: 'Badge',
    category: 'feedback',
    builder: (context) => 'Badge'
        .labelSmall(context)
        .fontWeight(FontWeight.bold)
        .textColor(Colors.white)
        .box(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          color: Colors.indigo,
          radius: 999,
        ),
  );
  DesignSystemCatalog.register(
    name: 'Tag',
    category: 'feedback',
    builder: (context) => 'Tag'
        .labelSmall(context)
        .box(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          color: Colors.teal.shade100,
          radius: 8,
          border: Border.all(color: Colors.teal),
        ),
  );
}

class FlutterDslShowcase extends StatelessWidget {
  const FlutterDslShowcase({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'flutter_dsl • Core API showcase',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      // Wrap once near the root: design tokens + the responsive scope (the
      // single source of truth for breakpoints) for every descendant.
      builder: (context, child) => DesignTokensScope(
        tokens: const DesignTokens(),
        child: ResponsiveScope(child: child!),
      ),
      home: const ShowcasePage(),
    );
  }
}

/// `@ResponsiveView` is a documentation-only marker; pairing it with
/// [ResponsiveStatelessWidget] makes the subtree resolve the current
/// [WindowSize] from the ambient [ResponsiveScope] (configured once at the app
/// level) and forward it to [buildResponsive].
@ResponsiveView()
@DesignSystemComponent(name: 'ShowcasePage', category: 'screens')
class ShowcasePage extends ResponsiveStatelessWidget {
  const ShowcasePage({super.key});

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('flutter_dsl • Core APIs'),
          actions: [
            _WindowSizeChip(size: size),
            const SizedBox(width: 12),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.devices), text: 'Responsive'),
              Tab(icon: Icon(Icons.style), text: 'Styling'),
              Tab(icon: Icon(Icons.text_fields), text: 'Text'),
              Tab(icon: Icon(Icons.toggle_on), text: 'Conditional'),
              Tab(icon: Icon(Icons.view_array), text: 'Layout'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ResponsiveTab(),
            _StylingTab(),
            _TextTab(),
            _ConditionalTab(),
            _LayoutTab(),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Reusable showcase helpers
// ============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  final String description;
  const _SectionHeader({required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return [
          title.titleMedium(context).fontWeight(FontWeight.w700),
          description
              .bodySmall(context)
              .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2)
        .paddingOnly(top: 20, bottom: 8, left: 4, right: 4);
  }
}

class _DemoCard extends StatelessWidget {
  final Widget child;
  final String? code;
  const _DemoCard({required this.child, this.code});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: [child, if (code != null) _CodeBlock(code: code!)]
          .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12)
          .paddingAll(16),
    );
  }
}

class _CodeBlock extends StatelessWidget {
  final String code;
  const _CodeBlock({required this.code});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child:
          SelectableText(
                code,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.5,
                ),
              )
              .paddingAll(12)
              .backgroundColor(
                Theme.of(context).colorScheme.surfaceContainerHighest,
              )
              .rounded(8),
    );
  }
}

class _WindowSizeChip extends StatelessWidget {
  final WindowSize size;
  const _WindowSizeChip({required this.size});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (size) {
      WindowSize.compact => (Colors.green, Icons.smartphone),
      WindowSize.medium => (Colors.cyan, Icons.tablet_mac),
      WindowSize.expanded => (Colors.blue, Icons.tablet),
      WindowSize.large => (Colors.indigo, Icons.laptop),
      WindowSize.extraLarge => (Colors.purple, Icons.desktop_windows),
    };
    return Chip(
      avatar: Icon(icon, color: color, size: 18),
      label: Text(
        size.name,
        style: TextStyle(fontWeight: FontWeight.w700, color: color),
      ),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
    );
  }
}

// ============================================================================
// Tab 1 — Responsive
// ============================================================================

class _ResponsiveTab extends StatelessWidget {
  const _ResponsiveTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          child: ListTile(
            leading: Icon(
              Icons.swap_horiz,
              color: Theme.of(context).colorScheme.onTertiaryContainer,
            ),
            title: 'Resize the window'
                .titleSmall(context)
                .fontWeight(FontWeight.bold),
            subtitle:
                ('Most demos below react to the current width. Drag the window '
                        'edge to slide between compact / medium / expanded / large '
                        '/ extraLarge.')
                    .bodySmall(context),
          ),
        ),
        const _SectionHeader(
          title: 'The rebuild contract, live',
          description:
              'Drag the window edge and watch the two counters diverge. The '
              'left one reads the window class and rebuilds only when you '
              'cross a breakpoint; the right one reads the raw width and '
              'rebuilds on every frame. That gap is what 2.0 bought.',
        ),
        const _DemoCard(
          code:
              'context.windowSize   // depends on the class  -> rare rebuilds\n'
              'context.windowWidth  // depends on the width  -> every frame',
          child: _RebuildRaceDemo(),
        ),
        const _SectionHeader(
          title: 'design tokens + .box + Responsive.value',
          description:
              'A single .box() driven by DesignTokensScope and '
              'Responsive.value — resize to watch the token-based padding '
              'change as you cross a class boundary.',
        ),
        Builder(
          builder: (context) {
            final t = DesignTokensScope.of(context);
            final pad = Responsive.value<double>(
              context,
              compact: t.space.sm,
              medium: t.space.lg,
              expanded: t.space.xl,
            );
            return _DemoCard(
              code:
                  'final t = DesignTokensScope.of(context);\n'
                  'content.box(\n'
                  '  padding: EdgeInsets.all(Responsive.value<double>(context,\n'
                  '    compact: t.space.sm, medium: t.space.lg,\n'
                  '    expanded: t.space.xl)),\n'
                  '  color: surface, radius: t.radius.lg)',
              child: 'token-driven padding = $pad (resize me)'
                  .bodyMedium(context)
                  .box(
                    padding: EdgeInsets.all(pad),
                    color: Theme.of(context).colorScheme.primaryContainer,
                    radius: t.radius.lg,
                  ),
            );
          },
        ),
        const _SectionHeader(
          title: 'Responsive.widget',
          description:
              'A builder per class, cascading down to the nearest class you '
              'supplied. Takes builders, not widgets, so only the selected '
              'branch is ever constructed.',
        ),
        Builder(
          builder: (context) => _DemoCard(
            code:
                'Responsive.widget(\n'
                '  context,\n'
                '  compact:  () => CompactLayout(),\n'
                '  medium:   () => MediumLayout(),\n'
                '  expanded: () => ExpandedLayout(),\n'
                ')',
            child: Responsive.widget(
              context,
              compact: () => const _LabeledBox(
                label: 'compact layout',
                color: Colors.green,
              ),
              medium: () =>
                  const _LabeledBox(label: 'medium layout', color: Colors.cyan),
              expanded: () => const _LabeledBox(
                label: 'expanded layout',
                color: Colors.blue,
              ),
              large: () => const _LabeledBox(
                label: 'large layout',
                color: Colors.indigo,
              ),
              extraLarge: () => const _LabeledBox(
                label: 'extraLarge layout',
                color: Colors.purple,
              ),
            ),
          ),
        ),
        const _SectionHeader(
          title: 'Responsive.value<T>',
          description:
              'Picks any value — here a padding — per class. Eager, because a '
              'thunk around a double would allocate a closure to save nothing.',
        ),
        Builder(
          builder: (ctx) {
            final padding = Responsive.value<double>(
              ctx,
              compact: 8,
              medium: 16,
              expanded: 32,
            );
            return _DemoCard(
              code:
                  'Responsive.value<double>(context,\n'
                  '  compact: 8, medium: 16, expanded: 32,\n'
                  ')',
              child: 'padding = ${padding.toInt()}px'
                  .bodyMedium(ctx)
                  .paddingAll(padding)
                  .backgroundColor(Theme.of(ctx).colorScheme.primaryContainer)
                  .rounded(8),
            );
          },
        ),
        const _SectionHeader(
          title: 'context.windowSize + atLeast / atMost',
          description:
              'The class itself, and ranges over it. There is deliberately no '
              'isMobile / isTablet / isDesktop: official guidance is that '
              'device type and window size are not strongly connected, and '
              'three device names cannot express medium versus expanded.',
        ),
        Builder(
          builder: (context) {
            final size = context.windowSize;
            return _DemoCard(
              code:
                  'final size = context.windowSize;\n'
                  'size.atLeast(WindowSize.expanded)\n'
                  'size.atMost(WindowSize.medium)',
              child:
                  [
                    'windowSize = ${size.name}'.bodyMedium(context),
                    'atLeast(expanded) = ${size.atLeast(WindowSize.expanded)}'
                        .bodyMedium(context),
                    'atMost(medium) = ${size.atMost(WindowSize.medium)}'
                        .bodyMedium(context),
                    const Spacing(h: 8),
                    Responsive.widget(
                      context,
                      compact: () => const Icon(
                        Icons.smartphone,
                        size: 48,
                        color: Colors.green,
                      ),
                      medium: () => const Icon(
                        Icons.tablet_mac,
                        size: 48,
                        color: Colors.cyan,
                      ),
                      expanded: () => const Icon(
                        Icons.tablet,
                        size: 48,
                        color: Colors.blue,
                      ),
                      large: () => const Icon(
                        Icons.laptop,
                        size: 48,
                        color: Colors.indigo,
                      ),
                      extraLarge: () => const Icon(
                        Icons.desktop_windows,
                        size: 48,
                        color: Colors.purple,
                      ),
                    ),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                  ),
            );
          },
        ),
        const _SectionHeader(
          title: '.onAtLeast / .onAtMost',
          description:
              'Chainable transforms applied only at a class and wider, or at '
              'a class and narrower. No BuildContext argument: each extension '
              'inserts its own Builder. onAtMost(compact) is "only on the '
              'narrowest class", which is what 1.x onMobile meant.',
        ),
        _DemoCard(
          code:
              'widget\n'
              '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
              '  .onAtLeast(WindowSize.large,\n'
              '      (w) => w.constrained(maxWidth: 320))\n'
              '\n'
              'widget.onAtMost(WindowSize.compact,\n'
              '    (w) => w.paddingAll(16))        // 1.x onMobile',
          child: [
            'onAtLeast: I grow with the class'
                .bodyMedium(context)
                .paddingAll(8)
                .backgroundColor(
                  Theme.of(context).colorScheme.secondaryContainer,
                )
                .rounded(8)
                .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))
                .onAtLeast(
                  WindowSize.large,
                  (w) => w.constrained(maxWidth: 320),
                ),
            'onAtMost: padded only on compact'
                .bodyMedium(context)
                .paddingAll(8)
                .backgroundColor(
                  Theme.of(context).colorScheme.tertiaryContainer,
                )
                .rounded(8)
                .onAtMost(WindowSize.compact, (w) => w.paddingAll(16)),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
        ),
        const _SectionHeader(
          title: '.visibleFrom / .hiddenFrom / .visibleUpTo',
          description:
              'Ranges over the classes, replacing the hideOnMobile family. '
              'Each inserts one Builder that depends on the class only, so a '
              'resize inside a class costs nothing.',
        ),
        _DemoCard(
          code:
              'widget.visibleFrom(WindowSize.expanded)\n'
              'widget.hiddenFrom(WindowSize.large)\n'
              'widget.visibleUpTo(WindowSize.medium)',
          child: [
            'Always visible'.bodyMedium(context),
            'Visible from expanded'
                .bodyMedium(context)
                .textColor(Colors.blue)
                .visibleFrom(WindowSize.expanded),
            'Hidden from large'
                .bodyMedium(context)
                .textColor(Colors.purple)
                .hiddenFrom(WindowSize.large),
            'Visible up to medium'
                .bodyMedium(context)
                .textColor(Colors.green)
                .visibleUpTo(WindowSize.medium),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4),
        ),
        const _SectionHeader(
          title: 'Responsive.value<Color>',
          description:
              'The same picker, for a value that is not a widget. This '
              'replaces the old .responsive({mobile, tablet, desktop}) chain, '
              'which named devices and could only wrap.',
        ),
        Builder(
          builder: (context) => _DemoCard(
            code:
                'widget.backgroundColor(\n'
                '  Responsive.value<Color>(context,\n'
                '    compact: green, medium: cyan, expanded: blue,\n'
                '    large: indigo, extraLarge: purple),\n'
                ')',
            child: 'background follows the window class'
                .bodyMedium(context)
                .paddingAll(12)
                .backgroundColor(
                  Responsive.value<Color>(
                    context,
                    compact: Colors.green.shade100,
                    medium: Colors.cyan.shade100,
                    expanded: Colors.blue.shade100,
                    large: Colors.indigo.shade100,
                    extraLarge: Colors.purple.shade100,
                  ),
                )
                .rounded(8),
          ),
        ),
        const _SectionHeader(
          title: 'Responsive.bucket<T>',
          description:
              'Requires an answer for every class, so the compiler refuses a '
              'half-finished decision. A switch on context.windowSize is '
              'equally exhaustive and equally idiomatic; this form exists '
              'because named parameters read better inside a widget tree.',
        ),
        Builder(
          builder: (context) {
            final columns = Responsive.bucket<int>(
              context,
              compact: () => 1,
              medium: () => 2,
              expanded: () => 3,
              large: () => 4,
              extraLarge: () => 6,
            );
            return _DemoCard(
              code:
                  'Responsive.bucket<int>(context,\n'
                  '  compact: () => 1, medium: () => 2, expanded: () => 3,\n'
                  '  large: () => 4, extraLarge: () => 6,\n'
                  ')',
              child:
                  [
                    'columns = $columns'.bodyMedium(context),
                    [
                      for (var i = 0; i < columns; i++)
                        ColoredBox(color: Theme.of(context).colorScheme.primary)
                            .square(28),
                    ].row(spacing: 8),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                  ),
            );
          },
        ),
        const _SectionHeader(
          title: 'ResponsiveGrid',
          description:
              'Equal-width columns whose count adapts. Reach for .extent '
              'first: a grid of cards wants "no narrower than 280", not '
              '"three columns", and stated that way it is right in any slot '
              'without a breakpoint in sight.',
        ),
        _DemoCard(
          code:
              'ResponsiveGrid.extent(\n'
              '  minItemWidth: 280,\n'
              '  spacing: 8,\n'
              '  children: cards,\n'
              ')',
          child: ResponsiveGrid.extent(
            minItemWidth: 280,
            spacing: 8,
            children: [
              for (var i = 1; i <= 6; i++)
                Builder(
                  builder: (context) => 'card $i'
                      .bodyMedium(context)
                      .center()
                      .box(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        color: Theme.of(context).colorScheme.primaryContainer,
                        radius: 8,
                      ),
                ),
            ],
          ),
        ),
        const _SectionHeader(
          title: 'TwoPane',
          description:
              'Side by side from expanded upwards, stacked below it. Neither '
              'pane is ever hidden — dropping one would need navigation '
              'state to get it back, and that belongs to the app.',
        ),
        _DemoCard(
          code:
              'TwoPane(\n'
              '  start: const ListPane(),\n'
              '  end: const DetailPane(),\n'
              '  startFlex: 2,\n'
              '  endFlex: 3,\n'
              '  gap: 12,\n'
              ')',
          child: Builder(
            builder: (context) {
              final scheme = Theme.of(context).colorScheme;
              Widget pane(String label, Color color) => label
                  .bodyMedium(context)
                  .center()
                  .box(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    color: color,
                    radius: 8,
                  );
              return TwoPane(
                startFlex: 2,
                endFlex: 3,
                gap: 12,
                start: pane('list', scheme.secondaryContainer),
                end: pane('detail', scheme.tertiaryContainer),
              );
            },
          ),
        ),
        const _SectionHeader(
          title: 'Breakpoints of your own',
          description:
              'Thresholds are List<double> in 2.0, so a bare '
              'const [600, 840, 1200, 1600] is a List<int> and will not '
              'compile. Set them once on the app-level ResponsiveScope; '
              'ConstraintScope takes the same parameter, which is what lets '
              'the two identical 500dp slots below classify on different '
              'scales.',
        ),
        const _DemoCard(
          code:
              'ResponsiveScope(\n'
              '  breakpoints: const [600.0, 840.0, 1200.0, 1600.0],\n'
              '  child: child!,\n'
              ')',
          child: _CustomBreakpointsDemo(),
        ),
        const _SectionHeader(
          title: 'context.windowSize / context.windowWidth',
          description:
              'Direct readouts. windowSize depends on the class, so it does '
              'not rebuild until a threshold is crossed. windowWidth depends '
              'on the width and rebuilds on every pixel — reach for it only '
              'when you genuinely need the number. The thresholds come from '
              'ResponsiveModel.breakpointsOf, in a Builder of its own: '
              'reading all three in one widget is what 1.x '
              'ResponsiveScope.dataOf did, and depending on everything at '
              'once is what the aspect split exists to avoid.',
        ),
        Builder(
          builder: (ctx) => _DemoCard(
            code:
                'final size = context.windowSize;\n'
                'final width = context.windowWidth;\n'
                'final thresholds = ResponsiveModel.breakpointsOf(context);',
            child: [
              'windowSize: ${ctx.windowSize.name}'.bodyMedium(ctx),
              'windowWidth: ${ctx.windowWidth.toInt()}px'.bodyMedium(ctx),
              // Its own Builder, so the one line that needs the thresholds is
              // the only thing subscribed to them.
              Builder(
                builder: (c) =>
                    'breakpoints: ${ResponsiveModel.breakpointsOf(c)}'
                        .bodyMedium(c),
              ),
            ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4),
          ),
        ),
        const _SectionHeader(
          title: 'Marker annotations',
          description: 'Documentation markers (no runtime effect). Pair @ResponsiveView with the base class for resolution; set breakpoints once on the app-level ResponsiveScope.',
        ),
        _DemoCard(
          code:
              '@ResponsiveView()\n'
              "@DesignSystemComponent(name: 'ShowcasePage')\n"
              'class ShowcasePage extends ResponsiveStatelessWidget {\n'
              '  …\n'
              '}',
          child:
              ('This very page uses `ResponsiveStatelessWidget` as its base, so '
                      'it resolves the current `WindowSize` from the app-level '
                      '`ResponsiveScope` (the single source of truth for '
                      'breakpoints). A `ResponsiveStatefulWidget` + '
                      '`ResponsiveState<T>` pair is also available for stateful '
                      'screens.')
                  .bodyMedium(context),
        ),
      ],
    );
  }
}

class _LabeledBox extends StatelessWidget {
  final String label;
  final Color color;
  const _LabeledBox({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return label
        .bodyLarge(context)
        .fontWeight(FontWeight.w600)
        .textColor(Colors.white)
        .center()
        .paddingAll(20)
        .backgroundColor(color)
        .rounded(8);
  }
}

// ============================================================================
// Tab 2 — Styling
// ============================================================================

class _StylingTab extends StatelessWidget {
  const _StylingTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionHeader(
          title: '.box(...) — many decorations, one node',
          description: 'Collapses padding + color + radius + border + shadow into a single Container instead of a wrapper per property.',
        ),
        _DemoCard(
          code:
              'content.box(padding: EdgeInsets.all(12), color: surface,\n'
              '  radius: 12, border: Border.all(color: outline))',
          child: [
            'one .box() node'
                .bodyMedium(context)
                .box(
                  padding: const EdgeInsets.all(12),
                  color: Theme.of(context).colorScheme.primaryContainer,
                  radius: 12,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
            'with shadow'
                .bodyMedium(context)
                .box(
                  padding: const EdgeInsets.all(12),
                  color: Theme.of(context).colorScheme.surface,
                  radius: 12,
                  boxShadow: const [
                    BoxShadow(
                      blurRadius: 8,
                      color: Colors.black26,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
          ].row(spacing: 8, mainAxisAlignment: MainAxisAlignment.start),
        ),
        const _SectionHeader(
          title: 'DesignSystemCatalog — component inventory',
          description: 'Opt-in runtime registry that pairs with @DesignSystemComponent to build in-app galleries (no codegen).',
        ),
        _DemoCard(
          code:
              'DesignSystemCatalog.register(name: ..., builder: ...);\n'
              'for (final e in DesignSystemCatalog.entries) Gallery(e);',
          child: [
            '${DesignSystemCatalog.entries.length} components registered'
                .bodySmall(context)
                .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
            [
              for (final e in DesignSystemCatalog.entries)
                Builder(builder: e.builder),
            ].row(spacing: 8, mainAxisAlignment: MainAxisAlignment.start),
          ].column(spacing: 8, crossAxisAlignment: CrossAxisAlignment.start),
        ),
        const _SectionHeader(
          title: '.paddingAll / .paddingSymmetric / .paddingOnly',
          description: 'Wrap in Padding without nesting.',
        ),
        _DemoCard(
          code:
              'widget.paddingAll(16)\n'
              'widget.paddingSymmetric(horizontal: 24, vertical: 4)\n'
              'widget.paddingOnly(left: 32, top: 8)',
          child: [
            'paddingAll(16)'
                .bodyMedium(context)
                .paddingAll(16)
                .backgroundColor(Colors.amber.shade100),
            'paddingSymmetric(h: 24, v: 4)'
                .bodyMedium(context)
                .paddingSymmetric(horizontal: 24, vertical: 4)
                .backgroundColor(Colors.green.shade100),
            'paddingOnly(left: 32, top: 8)'
                .bodyMedium(context)
                .paddingOnly(left: 32, top: 8)
                .backgroundColor(Colors.blue.shade100),
          ].column(spacing: 8, crossAxisAlignment: CrossAxisAlignment.start),
        ),
        const _SectionHeader(
          title: '.rounded(radius) + .backgroundColor(color)',
          description: 'ClipRRect + ColoredBox (lighter than Container).',
        ),
        _DemoCard(
          code: 'widget.backgroundColor(color).rounded(radius)',
          child: [
            for (final r in [4.0, 12.0, 24.0])
              'r=$r'
                  .bodyMedium(context)
                  .fontWeight(FontWeight.bold)
                  .textColor(Colors.white)
                  .paddingAll(14)
                  .backgroundColor(Theme.of(context).colorScheme.primary)
                  .rounded(r),
          ].row(spacing: 8, mainAxisAlignment: MainAxisAlignment.start),
        ),
        const _SectionHeader(
          title: '.center / .align',
          description: 'Wrap in Center or Align(Alignment).',
        ),
        _DemoCard(
          code:
              'widget.center()\n'
              'widget.align(Alignment.bottomRight)',
          child: SizedBox(
            height: 100,
            child: Stack(
              children: [
                'centered'
                    .bodyMedium(context)
                    .paddingAll(6)
                    .backgroundColor(Colors.amber.shade100)
                    .rounded(4)
                    .center(),
                'bottom right'
                    .bodySmall(context)
                    .paddingAll(6)
                    .backgroundColor(Colors.green.shade100)
                    .rounded(4)
                    .align(Alignment.bottomRight),
              ],
            ),
          ),
        ),
        const _SectionHeader(
          title: 'Sizing chain',
          description: '.size / .width / .height / .square / .constrained / .aspectRatio — compact wrappers for SizedBox / ConstrainedBox / AspectRatio.',
        ),
        _DemoCard(
          code:
              'widget.square(48)\n'
              'widget.size(80, 48)\n'
              'widget.aspectRatio(2).width(96)\n'
              'widget.constrained(maxWidth: 200)',
          child: [
            const ColoredBox(color: Colors.red).square(48),
            const ColoredBox(color: Colors.green).size(80, 48),
            const ColoredBox(color: Colors.blue).aspectRatio(2).width(96),
          ].row(spacing: 8, mainAxisAlignment: MainAxisAlignment.start),
        ),
        const _SectionHeader(
          title: '.onTap(callback)',
          description: 'Wrap in GestureDetector. Try tapping the chip.',
        ),
        const _OnTapDemo(),
      ],
    );
  }
}

class _OnTapDemo extends StatefulWidget {
  const _OnTapDemo();

  @override
  State<_OnTapDemo> createState() => _OnTapDemoState();
}

class _OnTapDemoState extends State<_OnTapDemo> {
  int taps = 0;

  @override
  Widget build(BuildContext context) {
    return _DemoCard(
      code: 'widget.onTap(() => setState(() => taps++))',
      child: 'tapped $taps times'
          .bodyLarge(context)
          .fontWeight(FontWeight.w600)
          .textColor(Theme.of(context).colorScheme.onPrimaryContainer)
          .paddingAll(16)
          .backgroundColor(Theme.of(context).colorScheme.primaryContainer)
          .rounded(12)
          .onTap(() => setState(() => taps++)),
    );
  }
}

// ============================================================================
// Tab 3 — Text
// ============================================================================

class _TextTab extends StatelessWidget {
  const _TextTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionHeader(
          title: 'Theme text tokens (12)',
          description:
              'String → Text using Theme.textTheme.* — no manual TextStyle.',
        ),
        _DemoCard(
          code:
              "'Title'.headlineLarge(context)\n"
              "'Body'.bodyMedium(context)\n"
              '// 12 methods: headline*/title*/body*/label* × Large/Medium/Small',
          child: [
            'headlineLarge'.headlineLarge(context),
            'headlineMedium'.headlineMedium(context),
            'headlineSmall'.headlineSmall(context),
            'titleLarge'.titleLarge(context),
            'titleMedium'.titleMedium(context),
            'titleSmall'.titleSmall(context),
            'bodyLarge'.bodyLarge(context),
            'bodyMedium'.bodyMedium(context),
            'bodySmall'.bodySmall(context),
            'labelLarge'.labelLarge(context),
            'labelMedium'.labelMedium(context),
            'labelSmall'.labelSmall(context),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6),
        ),
        const _SectionHeader(
          title: '.fontSize / .fontWeight / .textColor',
          description: 'Chained TextStyle merges on top of a theme token. Original style fields are preserved.',
        ),
        _DemoCard(
          code:
              "'Hello, World'.titleLarge(context)\n"
              '  .fontSize(36)\n'
              '  .fontWeight(FontWeight.w800)\n'
              '  .textColor(Theme.colorScheme.primary)',
          child: 'Hello, World'
              .titleLarge(context)
              .fontSize(36)
              .fontWeight(FontWeight.w800)
              .textColor(Theme.of(context).colorScheme.primary),
        ),
        const _SectionHeader(
          title: '.italic / .underline / .letterSpacing / .lineHeight',
          description: 'More TextStyle deltas chainable on a Text.',
        ),
        _DemoCard(
          code:
              'text.italic()\n'
              'text.underline()\n'
              'text.letterSpacing(4)\n'
              'text.lineHeight(2)',
          child: [
            'italic'.bodyLarge(context).italic(),
            'underline'.bodyLarge(context).underline(),
            'l e t t e r  s p a c e d'.bodyLarge(context).letterSpacing(4),
            'line\nheight\nmultiplier'.bodyLarge(context).lineHeight(2),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
        ),
      ],
    );
  }
}

// ============================================================================
// Tab 4 — Conditional
// ============================================================================

class _ConditionalTab extends StatefulWidget {
  const _ConditionalTab();

  @override
  State<_ConditionalTab> createState() => _ConditionalTabState();
}

enum _Status { ready, loading, error }

class _ConditionalTabState extends State<_ConditionalTab> {
  bool isVisible = true;
  bool isHighlighted = false;
  bool isError = false;
  bool isWarning = false;
  _Status status = _Status.ready;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionHeader(
          title: '.visible(bool)',
          description: 'Returns SizedBox.shrink when false.',
        ),
        _DemoCard(
          code: 'widget.visible(isVisible)',
          child: [
            SwitchListTile(
              value: isVisible,
              title: const Text('isVisible'),
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => isVisible = v),
            ),
            'I am the widget'
                .bodyLarge(context)
                .paddingAll(12)
                .backgroundColor(
                  Theme.of(context).colorScheme.tertiaryContainer,
                )
                .rounded(8)
                .visible(isVisible),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
        ),
        const _SectionHeader(
          title: '.onTrue / .onFalse',
          description: 'Apply a transform only when the condition matches. Returns original otherwise.',
        ),
        _DemoCard(
          code:
              'card\n'
              '  .onTrue(isHighlighted,\n'
              '    (w) => w.backgroundColor(Colors.yellow))\n'
              '  .onFalse(isHighlighted,\n'
              '    (w) => w.backgroundColor(surface))',
          child: [
            SwitchListTile(
              value: isHighlighted,
              title: const Text('isHighlighted'),
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => isHighlighted = v),
            ),
            'background depends on toggle'
                .bodyLarge(context)
                .paddingAll(16)
                .rounded(12)
                .onTrue(
                  isHighlighted,
                  (w) => w.backgroundColor(Colors.yellow.shade300),
                )
                .onFalse(
                  isHighlighted,
                  (w) => w.backgroundColor(
                    Theme.of(context).colorScheme.surfaceContainer,
                  ),
                ),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
        ),
        const _SectionHeader(
          title: '.when({bool: transform, …})',
          description:
              'First true case wins. Falls through to original if none match.',
        ),
        _DemoCard(
          code:
              'card.when({\n'
              '  isError:   (w) => w.backgroundColor(Colors.red.shade100),\n'
              '  isWarning: (w) => w.backgroundColor(Colors.orange.shade100),\n'
              '})',
          child: [
            SwitchListTile(
              value: isError,
              title: const Text('isError (wins over isWarning)'),
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => isError = v),
            ),
            SwitchListTile(
              value: isWarning,
              title: const Text('isWarning'),
              contentPadding: EdgeInsets.zero,
              onChanged: (v) => setState(() => isWarning = v),
            ),
            'level: ${isError
                    ? 'error'
                    : isWarning
                    ? 'warning'
                    : 'normal'}'
                .bodyLarge(context)
                .paddingAll(16)
                .rounded(12)
                .when({
                  isError: (w) => w.backgroundColor(Colors.red.shade100),
                  isWarning: (w) => w.backgroundColor(Colors.orange.shade100),
                }),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 4),
        ),
        const _SectionHeader(
          title: 'WhenWidget<T>',
          description: 'Value-dispatched widget switch with optional orElse.',
        ),
        _DemoCard(
          code:
              'WhenWidget<Status>(\n'
              '  value: status,\n'
              '  cases: {\n'
              '    Status.ready:   () => Icon(Icons.check_circle),\n'
              '    Status.loading: () => CircularProgressIndicator(),\n'
              '    Status.error:   () => Icon(Icons.error),\n'
              '  },\n'
              ')',
          child: [
            SegmentedButton<_Status>(
              segments: const [
                ButtonSegment(
                  value: _Status.ready,
                  label: Text('ready'),
                  icon: Icon(Icons.check_circle),
                ),
                ButtonSegment(
                  value: _Status.loading,
                  label: Text('loading'),
                  icon: Icon(Icons.refresh),
                ),
                ButtonSegment(
                  value: _Status.error,
                  label: Text('error'),
                  icon: Icon(Icons.error),
                ),
              ],
              selected: {status},
              onSelectionChanged: (s) => setState(() => status = s.first),
            ),
            WhenWidget<_Status>(
              value: status,
              cases: {
                _Status.ready: () => const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 48,
                ),
                _Status.loading: () => const SizedBox(
                  width: 48,
                  height: 48,
                  child: CircularProgressIndicator(),
                ),
                _Status.error: () =>
                    const Icon(Icons.error, color: Colors.red, size: 48),
              },
            ).center(),
          ].column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16),
        ),
      ],
    );
  }
}

// ============================================================================
// Tab 5 — Layout
// ============================================================================

class _LayoutTab extends StatelessWidget {
  const _LayoutTab();

  @override
  Widget build(BuildContext context) {
    Widget box(Color c) => ColoredBox(color: c).square(28);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionHeader(
          title: 'Spacing widget',
          description: 'Fixed gap between siblings. Factories: square / horizontal / vertical / none.',
        ),
        _DemoCard(
          code:
              'Spacing(w: 16)        // horizontal gap\n'
              'Spacing(h: 16)        // vertical gap\n'
              'Spacing.square(24)\n'
              'Spacing.none()',
          child: [
            Row(
              children: [
                box(Colors.indigo),
                const Spacing(w: 8),
                box(Colors.indigo),
                const Spacing(w: 24),
                box(Colors.indigo),
                const Spacing(w: 48),
                box(Colors.indigo),
              ],
            ),
            'gaps: 8, 24, 48 px'.bodySmall(context),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8),
        ),
        const _SectionHeader(
          title: 'Iterable<Widget>.row / .column',
          description: 'Build a Row/Column from a list with a built-in `spacing` parameter.',
        ),
        _DemoCard(
          code:
              '[a, b, c].row(spacing: 8)\n'
              '[a, b, c].column(spacing: 4, crossAxisAlignment: …)',
          child: [
            [
              const Icon(Icons.star, color: Colors.amber),
              'Rated 4.9'.bodyMedium(context),
              const Icon(Icons.thumb_up, color: Colors.blue),
              '1.2k likes'.bodyMedium(context),
            ].row(spacing: 8),
            [
              'first'.bodyMedium(context).fontWeight(FontWeight.bold),
              'second'.bodyMedium(context),
              'third'.bodyMedium(context),
            ].column(spacing: 4, crossAxisAlignment: CrossAxisAlignment.start),
          ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 16),
        ),
        const _SectionHeader(
          title: '.expanded / .flex',
          description: 'Children claim available space inside a Row/Column.',
        ),
        _DemoCard(
          code:
              '[\n'
              '  a.expanded(),\n'
              '  b.flex(2),\n'
              '  c.expanded(),\n'
              '].row()',
          child: SizedBox(
            height: 56,
            child: [
              'flex 1'
                  .bodyMedium(context)
                  .textColor(Colors.white)
                  .center()
                  .backgroundColor(Colors.red)
                  .expanded(),
              'flex 2'
                  .bodyMedium(context)
                  .textColor(Colors.white)
                  .center()
                  .backgroundColor(Colors.amber.shade700)
                  .flex(2),
              'flex 1'
                  .bodyMedium(context)
                  .textColor(Colors.white)
                  .center()
                  .backgroundColor(Colors.green)
                  .expanded(),
            ].row(),
          ),
        ),
        const _SectionHeader(
          title: 'ConstraintScope — a component adapting to its own slot',
          description:
              'ResponsiveScope answers for the app window; ConstraintScope '
              'answers for the space a widget was handed. Both publish the '
              'same inherited model, so every helper below re-resolves '
              'against the nearer one. The two cards below are the same '
              'widget in a 280dp slot and in a 620dp slot — scroll the row '
              'sideways on a narrow window. Neither depends on how wide the '
              'window is.',
        ),
        const _DemoCard(
          code:
              'SizedBox(\n'
              '  width: 280,\n'
              '  child: ConstraintScope(\n'
              '    // compact in here, however wide the window is\n'
              '    builder: (context) => Responsive.widget(\n'
              '      context,\n'
              "      compact: () => const Stacked(),\n"
              "      medium: () => const SideBySide(),\n"
              '    ),\n'
              '  ),\n'
              ')',
          child: _SlotAwareDemo(),
        ),
      ],
    );
  }
}

/// The same 500dp slot classified on two different threshold scales.
///
/// 500dp is `compact` under Material 3 (below the 600dp boundary) and
/// `expanded` under the tighter custom scale, which is the point: the class a
/// widget sees is a function of the thresholds in force, not a fixed property
/// of its width.
class _CustomBreakpointsDemo extends StatelessWidget {
  const _CustomBreakpointsDemo();

  /// Deliberately tighter than Material 3 so the contrast is visible.
  static const _tighter = <double>[300, 450, 700, 900];

  @override
  // Fixed-width slots in a scrolling row, for the same reason as
  // _SlotAwareDemo: the comparison has to hold at any window size.
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _slot(context, 'material3', WindowSizeBreakpoints.material3),
        const SizedBox(width: 12),
        _slot(context, 'custom', _tighter),
      ],
    ),
  );

  static Widget _slot(
    BuildContext context,
    String label,
    List<double> breakpoints,
  ) => SizedBox(
    width: 500,
    child: ConstraintScope(
      breakpoints: breakpoints,
      builder: (context) =>
          [
                '$label: $breakpoints'
                    .labelSmall(context)
                    .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
                '500dp slot is ${context.windowSize.name}'
                    .titleSmall(context)
                    .fontWeight(FontWeight.w700),
              ]
              .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 2)
              .box(
                padding: const EdgeInsets.all(12),
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                radius: 10,
              ),
    ),
  );
}

/// Two live build counters: one depending on the window **class**, one on the
/// raw **width**.
///
/// Both halves are `const`, so a rebuild of the enclosing tab hands the same
/// widget instances back and `Element.updateChild` takes its identity fast
/// path — neither counter is force-rebuilt from above. Every tick you see
/// therefore came from an inherited-model notification, which is the only
/// thing that makes the comparison mean anything. (This is the same trap the
/// package's own rebuild tests document: count a widget that is reconstructed
/// each frame and you measure tree reconciliation, not notification.)
class _RebuildRaceDemo extends StatelessWidget {
  const _RebuildRaceDemo();

  @override
  Widget build(BuildContext context) => const Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: _ClassReadCounter()),
      SizedBox(width: 12),
      Expanded(child: _WidthReadCounter()),
    ],
  );
}

/// Rebuilds only when the window size class changes.
class _ClassReadCounter extends StatelessWidget {
  const _ClassReadCounter();

  /// Deliberately static: it must survive this widget's own disposal, since a
  /// `ListView` can recycle the element as the tab scrolls. "Since app start"
  /// is an honest label; a per-`State` counter would silently reset.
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

/// Rebuilds on every pixel of a resize.
class _WidthReadCounter extends StatelessWidget {
  const _WidthReadCounter();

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
          border: Border.all(color: color.withValues(alpha: 0.35)),
          radius: 10,
        );

/// Two identical cards in differently-sized slots, proving each adapts to the
/// space it was given rather than to the window.
class _SlotAwareDemo extends StatelessWidget {
  const _SlotAwareDemo();

  @override
  // Both slots are a fixed width, and the row scrolls rather than flexing.
  // An `Expanded` wide slot would be more idiomatic, but it only reaches
  // `medium` once it is handed 600dp, which needs a window around 930dp wide
  // once the 280dp slot, the gap and the list padding are accounted for.
  // Below that both cards read `compact` and the demo shows nothing — and it
  // would overflow under about 330dp. Fixed widths make the contrast the
  // point, at any window size.
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A narrow slot: this card reports `compact` however wide the
        // window is.
        SizedBox(width: 280, child: ConstraintScope(builder: _card)),
        const SizedBox(width: 16),
        // A wide slot: the same card, past the 600dp `medium` threshold, so
        // it lays itself out differently.
        SizedBox(width: 620, child: ConstraintScope(builder: _card)),
      ],
    ),
  );

  static Widget _card(BuildContext context) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('slot class: ${context.windowSize.name}'),
          const SizedBox(height: 8),
          Responsive.widget(
            context,
            compact: () => const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text('stacked'), Text('because the slot is narrow')],
            ),
            medium: () => const Row(
              children: [
                Text('side by side'),
                SizedBox(width: 8),
                Text('wider slot'),
              ],
            ),
          ),
        ],
      ).box(
        padding: const EdgeInsets.all(12),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        radius: 12,
      );
}
