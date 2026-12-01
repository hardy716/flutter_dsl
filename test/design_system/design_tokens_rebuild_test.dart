// `DesignTokensScope.updateShouldNotify` and the value equality it rests on.
//
// This was the last uncovered logic in the package, and it is the same kind
// of decision the responsive core was audited for: whether a consumer rebuilds
// when the scope above it does. If `DesignTokens`'s `==` were wrong in one
// direction every token reader would rebuild on every ancestor rebuild; wrong
// in the other, a real token change would never reach them.
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

class _Host extends StatefulWidget {
  const _Host({super.key, required this.child});

  final Widget child;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  DesignTokens tokens = const DesignTokens();
  int hostBuilds = 0;

  void setTokens(DesignTokens value) => setState(() => tokens = value);

  /// Rebuilds the host without changing the tokens at all.
  void touch() => setState(() {});

  @override
  Widget build(BuildContext context) {
    hostBuilds++;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DesignTokensScope(tokens: tokens, child: widget.child),
    );
  }
}

void main() {
  group('updateShouldNotify', () {
    testWidgets('an equal-valued rebuild does not wake consumers', (
      tester,
    ) async {
      final key = GlobalKey<_HostState>();
      var reads = 0;
      final consumer = Builder(
        builder: (context) {
          DesignTokensScope.of(context);
          reads++;
          return const SizedBox();
        },
      );

      await tester.pumpWidget(_Host(key: key, child: consumer));
      final base = reads;

      // A fresh const DesignTokens() with identical values.
      key.currentState!.setTokens(const DesignTokens());
      await tester.pump();
      key.currentState!.touch();
      await tester.pump();

      expect(key.currentState!.hostBuilds, greaterThan(1));
      expect(reads - base, 0, reason: 'equal tokens must notify nobody');
    });

    testWidgets('a changed scale wakes them with the new value', (
      tester,
    ) async {
      final key = GlobalKey<_HostState>();
      final seen = <double>[];
      final consumer = Builder(
        builder: (context) {
          seen.add(DesignTokensScope.of(context).space.md);
          return const SizedBox();
        },
      );

      await tester.pumpWidget(_Host(key: key, child: consumer));
      key.currentState!.setTokens(
        const DesignTokens(space: SpacingScale(md: 99)),
      );
      await tester.pump();

      expect(seen, <double>[16, 99]);
    });

    testWidgets('a changed radius wakes them too', (tester) async {
      final key = GlobalKey<_HostState>();
      final seen = <double>[];
      final consumer = Builder(
        builder: (context) {
          seen.add(DesignTokensScope.of(context).radius.pill);
          return const SizedBox();
        },
      );

      await tester.pumpWidget(_Host(key: key, child: consumer));
      key.currentState!.setTokens(
        const DesignTokens(radius: RadiusScale(pill: 7)),
      );
      await tester.pump();

      expect(seen, <double>[999, 7]);
    });
  });

  group('value equality', () {
    test('equal values are equal and hash alike', () {
      expect(const SpacingScale(), const SpacingScale());
      expect(const SpacingScale().hashCode, const SpacingScale().hashCode);
      expect(const RadiusScale(), const RadiusScale());
      expect(const RadiusScale().hashCode, const RadiusScale().hashCode);
      expect(const DesignTokens(), const DesignTokens());
      expect(const DesignTokens().hashCode, const DesignTokens().hashCode);
      expect(const DesignTokens(), DesignTokens.fallback);
    });

    test('a single differing field breaks equality', () {
      expect(const SpacingScale(xs: 1), isNot(const SpacingScale()));
      expect(const RadiusScale(pill: 1), isNot(const RadiusScale()));
      expect(
        const DesignTokens(space: SpacingScale(xs: 1)),
        isNot(const DesignTokens()),
      );
      // Every field participates, so a typo in `==` cannot hide behind the
      // others.
      for (final other in <SpacingScale>[
        const SpacingScale(xs: 99),
        const SpacingScale(sm: 99),
        const SpacingScale(md: 99),
        const SpacingScale(lg: 99),
        const SpacingScale(xl: 99),
        const SpacingScale(xxl: 99),
      ]) {
        expect(other, isNot(const SpacingScale()));
      }
      for (final other in <RadiusScale>[
        const RadiusScale(sm: 99),
        const RadiusScale(md: 99),
        const RadiusScale(lg: 99),
        const RadiusScale(pill: 99),
      ]) {
        expect(other, isNot(const RadiusScale()));
      }
    });
  });

  testWidgets('maybeOf reports whether a scope is actually present', (
    tester,
  ) async {
    DesignTokens? withScope;
    DesignTokens? without;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: DesignTokensScope(
          tokens: const DesignTokens(),
          child: Builder(
            builder: (context) {
              withScope = DesignTokensScope.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            without = DesignTokensScope.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(withScope, isNotNull);
    expect(without, isNull);
  });
}
