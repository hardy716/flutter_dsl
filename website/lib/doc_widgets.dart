// The documentation page's own building blocks.
//
// These use flutter_dsl wherever the package has something to offer — `.box`
// for the surfaces, the text extensions for type, `Iterable.column` for the
// stacks — so the chrome is itself a sample of the thing being documented.
//
// Every text-bearing widget takes an `L`, never a `String`, so a section
// cannot be written in one language only.
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

/// The monospace stack used for every code sample and measured figure.
const codeFont = 'monospace';

/// A section heading.
class DocHeading extends StatelessWidget {
  const DocHeading(this.title, {super.key, this.subtitle});

  final L title;
  final L? subtitle;

  @override
  Widget build(BuildContext context) =>
      [
            title(context).headlineSmall(context).fontWeight(FontWeight.w700),
            if (subtitle != null)
              subtitle!(context)
                  .bodyMedium(context)
                  .textColor(Theme.of(context).colorScheme.onSurfaceVariant),
          ]
          .column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 6)
          .paddingOnly(top: 32, bottom: 16);
}

/// A subheading inside a section.
class DocSubheading extends StatelessWidget {
  const DocSubheading(this.title, {super.key});

  final L title;

  @override
  Widget build(BuildContext context) =>
      title(context)
          .titleMedium(context)
          .fontWeight(FontWeight.w700)
          .paddingOnly(top: 28, bottom: 8);
}

/// A paragraph of prose.
class DocText extends StatelessWidget {
  const DocText(this.text, {super.key});

  final L text;

  @override
  Widget build(BuildContext context) =>
      text(context).bodyMedium(context).lineHeight(1.7).paddingOnly(bottom: 12);
}

/// A code sample. Horizontally scrollable rather than wrapped, because a
/// wrapped Dart snippet is harder to read than one you have to scroll.
class CodeBlock extends StatelessWidget {
  const CodeBlock(this.code, {super.key});

  final L code;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SelectableText(
            code(context),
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

  final L text;
  final L? title;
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
                      title!(context)
                          .labelLarge(context)
                          .fontWeight(FontWeight.w700)
                          .textColor(accent),
                    text(context).bodySmall(context).lineHeight(1.65),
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

  final L code;
  final Widget child;
  final L? caption;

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

    return [
          Responsive.widget(
            context,
            compact: () => [
              stage(),
              CodeBlock(code),
            ].column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12),
            expanded: () => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stage()),
                const Spacing(w: 14),
                Expanded(child: CodeBlock(code)),
              ],
            ),
          ),
          if (caption != null)
            caption!(context)
                .bodySmall(context)
                .textColor(scheme.onSurfaceVariant)
                .lineHeight(1.6)
                .paddingOnly(top: 8),
        ]
        .column(crossAxisAlignment: CrossAxisAlignment.start)
        .paddingOnly(bottom: 24);
  }
}

/// A data table that scrolls sideways instead of crushing its columns.
class DocTable extends StatelessWidget {
  const DocTable({super.key, required this.headers, required this.rows});

  final List<L> headers;
  final List<List<L>> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final head = Theme.of(context).textTheme.labelSmall?.copyWith(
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
            DataColumn(label: Text(h(context).toUpperCase(), style: head)),
        ],
        rows: [
          for (final row in rows)
            DataRow(
              cells: [
                for (final cell in row)
                  DataCell(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Text(
                        cell(context),
                        style: TextStyle(
                          // A cell that opens with a backtick is API text.
                          fontFamily: cell(context).startsWith('`')
                              ? codeFont
                              : null,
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

/// Notice that this page documents a version that is not on pub.dev yet.
///
/// Shown above every section. Placed in one section it would be an alibi: a
/// reader arriving at the migration page from a link would never see it.
class PreReleaseBanner extends StatelessWidget {
  const PreReleaseBanner({super.key});

  static const _title = L('공개 전 문서', 'Pre-release documentation');
  static const _body = L(
    '이 문서는 flutter_dsl 2.0.0을 설명하지만, 2.0.0은 아직 pub.dev에 게시되지 '
        '않았습니다. 현재 pub.dev 최신 버전은 1.1.0입니다 — dependencies에 ^2.0.0을 '
        '넣으면 아직 해석되지 않습니다.',
    'This documents flutter_dsl 2.0.0, which is not on pub.dev yet. The latest '
        'published version is 1.1.0, so a ^2.0.0 constraint will not resolve '
        'today.',
  );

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
                    _title(context)
                        .labelLarge(context)
                        .fontWeight(FontWeight.w700)
                        .textColor(scheme.onTertiaryContainer),
                    _body(context)
                        .bodySmall(context)
                        .lineHeight(1.65)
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
