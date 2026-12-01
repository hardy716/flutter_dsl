// Pins the 1.x -> 2.0 migration table in the README.
//
// Every row of that table is an equivalence claim, and an equivalence claim is
// the one kind of documentation error that silently changes a user's layout
// instead of failing their build. Four rows were wrong before this file
// existed: they mapped 1.x `desktop` onto 2.0 `expanded:`, which moves the
// 840-1199dp band from the tablet value to the desktop one.
//
// The 1.x semantics below are transcribed from flutter_dsl 1.1.0's own source,
// not from memory:
//
//   // screen_size.dart
//   bool get isMobile  => this == ScreenSize.compact;
//   bool get isTablet  => this == ScreenSize.medium || this == ScreenSize.expanded;
//   bool get isDesktop => this == ScreenSize.large  || this == ScreenSize.extraLarge;
//
//   // responsive_helpers.dart — Responsive.value and Responsive.when alike
//   if (size.isDesktop) return desktop ?? tablet ?? mobile;
//   if (size.isTablet)  return tablet ?? mobile;
//   return mobile;
//
//   // responsive_extensions.dart
//   hideOnMobile()  => visible when !isMobile
//   hideOnTablet()  => visible when !isTablet
//   hideOnDesktop() => visible when !isDesktop
//   onDesktop(f)    => applies when isDesktop
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// A width comfortably inside each class, under the Material 3 defaults.
const _widths = <WindowSize, double>{
  WindowSize.compact: 400,
  WindowSize.medium: 700,
  WindowSize.expanded: 1000,
  WindowSize.large: 1400,
  WindowSize.extraLarge: 1800,
};

bool _isMobile(WindowSize s) => s == WindowSize.compact;
bool _isTablet(WindowSize s) =>
    s == WindowSize.medium || s == WindowSize.expanded;
bool _isDesktop(WindowSize s) =>
    s == WindowSize.large || s == WindowSize.extraLarge;

/// 1.1.0's `Responsive.value` / `Responsive.when` / `ResponsiveBuilder.build`,
/// which all shared one fallback chain.
T _v1<T>(WindowSize size, {required T mobile, T? tablet, T? desktop}) {
  if (_isDesktop(size)) {
    return desktop ?? tablet ?? mobile;
  }
  if (_isTablet(size)) {
    return tablet ?? mobile;
  }
  return mobile;
}

/// Pumps a scope at a width inside [size] and hands the row under test a
/// context that resolves to it.
Future<void> _at(
  WidgetTester tester,
  WindowSize size,
  void Function(BuildContext context) body,
) async {
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: Size(_widths[size]!, 900)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveScope(
          child: Builder(
            builder: (context) {
              expect(
                context.windowSize,
                size,
                reason: '${_widths[size]}dp should be $size',
              );
              body(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Responsive.value: three arguments', () {
    for (final size in WindowSize.values) {
      testWidgets('$size', (tester) async {
        await _at(tester, size, (context) {
          expect(
            // What the table tells a reader to write.
            Responsive.value<String>(
              context,
              compact: 'a',
              medium: 'b',
              large: 'c',
            ),
            _v1(size, mobile: 'a', tablet: 'b', desktop: 'c'),
          );
        });
      });
    }
  });

  group('Responsive.value: mobile + desktop only', () {
    for (final size in WindowSize.values) {
      testWidgets('$size', (tester) async {
        await _at(tester, size, (context) {
          expect(
            Responsive.value<String>(context, compact: 'a', large: 'c'),
            _v1(size, mobile: 'a', desktop: 'c'),
          );
        });
      });
    }
  });

  group('Responsive.value: mobile + tablet only', () {
    for (final size in WindowSize.values) {
      testWidgets('$size', (tester) async {
        await _at(tester, size, (context) {
          expect(
            Responsive.value<String>(context, compact: 'a', medium: 'b'),
            _v1(size, mobile: 'a', tablet: 'b'),
          );
        });
      });
    }
  });

  testWidgets('mapping desktop onto expanded: is what the table warns about', (
    tester,
  ) async {
    // The reason the table says `large:` and says it loudly. This is the only
    // class where the two mappings disagree, and it is the band Material 3
    // windowing exists to distinguish.
    await _at(tester, WindowSize.expanded, (context) {
      expect(
        Responsive.value<String>(
          context,
          compact: 'a',
          medium: 'b',
          expanded: 'c',
        ),
        'c',
      );
      expect(
        _v1(WindowSize.expanded, mobile: 'a', tablet: 'b', desktop: 'c'),
        'b',
      );
    });
  });

  group('the visibility and transform rows', () {
    for (final size in WindowSize.values) {
      testWidgets('$size', (tester) async {
        await _at(tester, size, (context) {
          final s = context.windowSize;
          expect(
            s.atLeast(WindowSize.medium),
            !_isMobile(s),
            reason: 'hideOnMobile() -> visibleFrom(medium)',
          );
          expect(
            s.atMost(WindowSize.expanded),
            !_isDesktop(s),
            reason: 'hideOnDesktop() -> visibleUpTo(expanded)',
          );
          expect(
            s.atLeast(WindowSize.large),
            _isDesktop(s),
            reason: 'onDesktop(f) -> onAtLeast(large, f)',
          );
          expect(
            s.atMost(WindowSize.compact),
            _isMobile(s),
            reason:
                'onMobile(f) -> onAtMost(compact, f); nothing is narrower '
                'than compact, so "at most compact" is "only compact"',
          );
          expect(
            s == WindowSize.compact,
            _isMobile(s),
            reason: 'size.isMobile -> size == WindowSize.compact',
          );
          expect(
            s.atLeast(WindowSize.medium) && s.atMost(WindowSize.expanded),
            _isTablet(s),
            reason: 'size.isTablet -> atLeast(medium) && atMost(expanded)',
          );
          expect(
            !(s.atLeast(WindowSize.medium) && s.atMost(WindowSize.expanded)),
            !_isTablet(s),
            reason: 'hideOnTablet() -> the negation of that band',
          );
        });
      });
    }
  });
}
