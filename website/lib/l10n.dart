// 한국어 / 영어 두 언어. 번역은 문서 위젯 바깥이 아니라 호출 지점에 둡니다.
//
// 키 테이블과 ARB 파일을 쓰지 않는 이유는 이 사이트가 번역팀이 아니라 한 사람이
// 같은 커밋에서 양쪽을 고치는 문서이기 때문입니다. 키를 거치면 한쪽만 고치고 다른
// 쪽이 낡는 전형적인 실패가 생기고, 그걸 잡아줄 도구가 없습니다. `L(ko, en)`은
// 두 문장이 한 줄 안에 붙어 있어서 한쪽만 고치면 눈에 보입니다.
import 'package:material_ui/material_ui.dart';

/// 지원 언어.
enum AppLocale {
  ko('한국어', 'KO'),
  en('English', 'EN');

  const AppLocale(this.label, this.short);

  final String label;
  final String short;

  AppLocale get other => this == AppLocale.ko ? AppLocale.en : AppLocale.ko;
}

/// 한 조각의 양국어 텍스트.
@immutable
class L {
  const L(this.ko, this.en);

  /// 번역이 필요 없는 문자열 — 식별자, 코드, 수치.
  const L.same(String value) : ko = value, en = value;

  final String ko;
  final String en;

  String call(BuildContext context) => switch (DocLocale.of(context)) {
    AppLocale.ko => ko,
    AppLocale.en => en,
  };

  String forLocale(AppLocale locale) => switch (locale) {
    AppLocale.ko => ko,
    AppLocale.en => en,
  };
}

/// 현재 언어를 서브트리에 공개합니다.
///
/// `InheritedWidget`으로 둔 이유는 언어가 바뀔 때 본문 전체가 다시 그려져야 하기
/// 때문입니다 — 여기서는 aspect를 쪼갤 이유가 없습니다. 창 크기와 달리 언어는 한
/// 세션에 한두 번 바뀌고, 바뀌면 거의 모든 텍스트가 영향을 받습니다.
class DocLocale extends InheritedWidget {
  const DocLocale({super.key, required this.locale, required super.child});

  final AppLocale locale;

  static AppLocale of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DocLocale>()?.locale ??
      AppLocale.ko;

  @override
  bool updateShouldNotify(DocLocale oldWidget) => locale != oldWidget.locale;
}
