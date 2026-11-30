import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

class _Stateless extends ResponsiveStatelessWidget {
  const _Stateless(this.onBuild);
  final void Function(WindowSize) onBuild;

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) {
    onBuild(size);
    return const SizedBox();
  }
}

class _Stateful extends ResponsiveStatefulWidget {
  const _Stateful(this.onBuild);
  final void Function(WindowSize) onBuild;

  @override
  State<_Stateful> createState() => _StatefulState();
}

class _StatefulState extends ResponsiveState<_Stateful> {
  @override
  Widget buildResponsive(BuildContext context, WindowSize size) {
    widget.onBuild(size);
    return const SizedBox();
  }
}

Widget _at(double width, Widget child, {List<double>? breakpoints}) =>
    MediaQuery(
      data: MediaQueryData(size: Size(width, 900)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveScope(
          breakpoints: breakpoints ?? WindowSizeBreakpoints.material3,
          child: child,
        ),
      ),
    );

void main() {
  testWidgets('ResponsiveStatelessWidget receives the ambient class', (
    tester,
  ) async {
    late WindowSize seen;
    await tester.pumpWidget(_at(1000, _Stateless((s) => seen = s)));
    expect(seen, WindowSize.expanded);
  });

  testWidgets('ResponsiveStatefulWidget receives the ambient class', (
    tester,
  ) async {
    late WindowSize seen;
    await tester.pumpWidget(_at(1400, _Stateful((s) => seen = s)));
    expect(seen, WindowSize.large);
  });

  testWidgets('both honour the scope breakpoints, not Material 3 defaults', (
    tester,
  ) async {
    late WindowSize stateless;
    late WindowSize stateful;

    await tester.pumpWidget(
      _at(
        700,
        Column(
          children: [
            _Stateless((s) => stateless = s),
            _Stateful((s) => stateful = s),
          ],
        ),
        breakpoints: const <double>[900, 1200, 1500, 1800],
      ),
    );

    expect(stateless, WindowSize.compact);
    expect(stateful, WindowSize.compact);
  });

  testWidgets('a resize within one class does not rebuild them', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => _Stateless((_) => onBuild()),
      start: 700,
    );

    expect(
      rebuilds,
      0,
      reason: 'the base class must inherit the class-only dependency',
    );
  });
}
