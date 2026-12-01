// The documentation page's own building blocks.
//
// These use flutter_dsl wherever the package has something to offer — `.box`
// for the surfaces, the text extensions for type, `Iterable.column` for the
// stacks — so the chrome is itself a sample of the thing being documented.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

/// The monospace stack used for every code sample and measured figure.
const codeFont = 'monospace';

/// A section heading with the anchor id the sidebar scrolls to.
class DocHeading extends StatelessWidget {
  const DocHeading(this.title, {super.key, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) =>
      [
            title.headlineSmall(context).fontWeight(FontWeight.w700),
            if (subtitle != null)
              subtitle!
                  .bodyMedium(context)
                  .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
          ]
          .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6)
          .paddingOnly(top: 40, bottom: 16);
}

/// A subheading inside a section.
class DocSubheading extends StatelessWidget {
  const DocSubheading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => title
      .titleMedium(context)
      .fontWeight(FontWeight.w700)
      .paddingOnly(top: 28, bottom: 8);
}

/// A paragraph of prose.
class DocText extends StatelessWidget {
  const DocText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) =>
      text.bodyMedium(context).lineHeight(1.65).paddingOnly(bottom: 12);
}

/// A code sample. Horizontally scrollable rather than wrapped, because a
/// wrapped Dart snippet is harder to read than one you have to scroll.
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});

  final String code;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText(
            code,
            style: const TextStyle(
              fontFamily: codeFont,
              fontSize: 13,
              height: 1.6,
            ),
          ),
        )
        .box(
          padding: const EdgeInsets.all(14),
          color: scheme.surfaceContainerHighest,
          radius: 10,
          border: Border.all(color: scheme.outlineVariant),
        )
        .paddingOnly(bottom: 16);
  }
}

/// Which way a callout reads.
enum CalloutTone { note, warning, measured }

/// A highlighted aside.
class Callout extends StatelessWidget {
  const Callout(
    this.text, {
    super.key,
    this.tone = CalloutTone.note,
    this.title,
  });

  final String text;
  final String? title;
  final CalloutTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color accent, IconData icon) = switch (tone) {
      CalloutTone.note => (scheme.primary, Icons.info_outline),
      CalloutTone.warning => (scheme.error, Icons.warning_amber_rounded),
      CalloutTone.measured => (scheme.tertiary, Icons.straighten),
    };
    return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: accent),
            const Spacing(w: 10),
            Expanded(
              child:
                  [
                    if (title != null)
                      title!
                          .labelLarge(context)
                          .fontWeight(FontWeight.w700)
                          .textColor(accent),
                    text.bodySmall(context).lineHeight(1.6),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                  ),
            ),
          ],
        )
        .box(
          padding: const EdgeInsets.all(14),
          color: accent.withValues(alpha: 0.07),
          radius: 10,
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        )
        .paddingOnly(bottom: 16);
  }
}

/// A live demo beside the code that produced it.
///
/// Stacks on `compact` and `medium`, sits side by side from `expanded` up —
/// decided with `Responsive.widget`, so the page is doing the thing it is
/// describing two paragraphs above.
class LiveDemo extends StatelessWidget {
  const LiveDemo({
    super.key,
    required this.code,
    required this.child,
    this.caption,
  });

  final String code;
  final Widget child;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    Widget stage() => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: [
        'LIVE'
            .labelSmall(context)
            .fontWeight(FontWeight.w700)
            .textColor(scheme.tertiary)
            .letterSpacing(1.1),
        child,
      ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10),
    );

    Widget source() => CodeBlock(code);

    return [
          Responsive.widget(
            context,
            compact: () => [
              stage(),
              source(),
            ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12),
            expanded: () => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stage()),
                const Spacing(w: 14),
                Expanded(child: source()),
              ],
            ),
          ),
          if (caption != null)
            caption!
                .bodySmall(context)
                .textColor(scheme.onSurfaceVariant)
                .paddingOnly(top: 8),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start)
        .paddingOnly(bottom: 24);
  }
}

/// A data table that scrolls sideways instead of crushing its columns.
class DocTable extends StatelessWidget {
  const DocTable({super.key, required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    TextStyle? head() => Theme.of(context).textTheme.labelSmall?.copyWith(
      fontWeight: FontWeight.w700,
      color: scheme.onSurfaceVariant,
      letterSpacing: .6,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowHeight: 40,
        dataRowMinHeight: 38,
        dataRowMaxHeight: double.infinity,
        columnSpacing: 28,
        columns: [
          for (final h in headers)
            DataColumn(label: Text(h.toUpperCase(), style: head())),
        ],
        rows: [
          for (final r in rows)
            DataRow(
              cells: [
                for (final c in r)
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Text(
                        c,
                        style: TextStyle(
                          fontFamily: c.startsWith('`') ? codeFont : null,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    ).paddingOnly(bottom: 20);
  }
}

/// A labelled sample box used inside demos.
class SampleBox extends StatelessWidget {
  const SampleBox(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return label
        .labelLarge(context)
        .fontWeight(FontWeight.w600)
        .textColor(c)
        .box(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: c.withValues(alpha: 0.1),
          radius: 8,
          border: Border.all(color: c.withValues(alpha: 0.35)),
        );
  }
}

/// The resolved window class as a chip. Depends on the class only, so it
/// repaints a handful of times in a session rather than on every frame.
class WindowClassChip extends StatelessWidget {
  const WindowClassChip({super.key});

  @override
  Widget build(BuildContext context) {
    final size = context.windowSize;
    final (Color color, IconData icon) = switch (size) {
      WindowSize.compact => (Colors.green, Icons.smartphone),
      WindowSize.medium => (Colors.cyan, Icons.tablet_mac),
      WindowSize.expanded => (Colors.blue, Icons.tablet),
      WindowSize.large => (Colors.indigo, Icons.laptop),
      WindowSize.extraLarge => (Colors.purple, Icons.desktop_windows),
    };
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        size.name,
        style: TextStyle(fontWeight: FontWeight.w700, color: color),
      ),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// 아직 pub.dev에 게시되지 않은 버전을 설명하고 있다는 고지.
///
/// 모든 섹션 위에 한 번씩 나타납니다. 한 섹션에만 두면 다른 섹션으로 바로 들어온
/// 독자는 보지 못하고, 그러면 고지가 아니라 알리바이입니다.
class PreReleaseBanner extends StatelessWidget {
  const PreReleaseBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.schedule_outlined,
              size: 18,
              color: scheme.onTertiaryContainer,
            ),
            const Spacing(w: 10),
            Expanded(
              child:
                  [
                    '공개 전 문서'
                        .labelLarge(context)
                        .fontWeight(FontWeight.w700)
                        .textColor(scheme.onTertiaryContainer),
                    ('이 문서는 flutter_dsl 2.0.0을 설명하지만, 2.0.0은 아직 pub.dev에 '
                            '게시되지 않았습니다. 현재 pub.dev 최신 버전은 1.1.0입니다 — '
                            'dependencies에 ^2.0.0을 넣으면 아직 해석되지 않습니다.')
                        .bodySmall(context)
                        .lineHeight(1.6)
                        .textColor(scheme.onTertiaryContainer),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                  ),
            ),
          ],
        )
        .box(
          padding: const EdgeInsets.all(14),
          color: scheme.tertiaryContainer,
          radius: 10,
        )
        .paddingOnly(top: 16);
  }
}
