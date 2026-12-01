// 여섯 언어. 번역은 키 테이블이 아니라 쓰이는 자리에 그대로 둡니다.
//
// ARB 파일을 쓰지 않는 이유는 번역팀이 아니라 한 사람이 같은 커밋에서 여섯 쪽을
// 함께 고치기 때문입니다. 키를 거치면 한 언어만 고치고 나머지가 낡아도 아무도
// 모르고, 그걸 잡아줄 도구도 없습니다. L 은 여섯 언어를 한 자리에 묶어두고,
// 하나라도 빠지면 컴파일이 되지 않습니다.
import 'package:material_ui/material_ui.dart';

/// 지원 언어.
///
/// 이름은 그 언어로 적습니다. 메뉴에서 자기 언어를 찾는 사람은 지금 읽고 있는
/// 언어를 모르는 사람입니다. 'Korean' 이라고 적어두면 그 사람에게는 안 보입니다.
enum AppLocale {
  ko('한국어', 'KO'),
  en('English', 'EN'),
  ja('日本語', 'JA'),
  zh('中文', 'ZH'),
  es('Español', 'ES'),
  fr('Français', 'FR');

  const AppLocale(this.label, this.short);

  /// 메뉴에 그대로 쓰이는 이름.
  final String label;

  /// 앱바에 들어가는 두 글자.
  final String short;
}

/// 한 문장의 여섯 언어판.
///
/// 이름 있는 인자를 쓰는 건 길어서가 아니라, 세 번째 자리가 일본어인지 중국어인지
/// 세어가며 읽게 만들지 않기 위해서입니다.
@immutable
class L {
  const L({
    required this.ko,
    required this.en,
    required this.ja,
    required this.zh,
    required this.es,
    required this.fr,
  });

  /// 번역할 것이 없는 문자열. 식별자, 코드, 숫자.
  const L.same(String value)
    : ko = value,
      en = value,
      ja = value,
      zh = value,
      es = value,
      fr = value;

  final String ko;
  final String en;
  final String ja;
  final String zh;
  final String es;
  final String fr;

  /// 현재 언어로 읽습니다.
  String call(BuildContext context) => forLocale(DocLocale.of(context));

  String forLocale(AppLocale locale) => switch (locale) {
    AppLocale.ko => ko,
    AppLocale.en => en,
    AppLocale.ja => ja,
    AppLocale.zh => zh,
    AppLocale.es => es,
    AppLocale.fr => fr,
  };
}

/// 현재 언어를 서브트리에 알립니다.
///
/// 창 크기와 달리 언어는 한 세션에 한두 번 바뀌고, 바뀌면 거의 모든 텍스트가
/// 영향을 받습니다. aspect 를 쪼갤 이유가 없어서 평범한 InheritedWidget 입니다.
class DocLocale extends InheritedWidget {
  const DocLocale({super.key, required this.locale, required super.child});

  final AppLocale locale;

  static AppLocale of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DocLocale>()?.locale ??
      AppLocale.ko;

  @override
  bool updateShouldNotify(DocLocale oldWidget) => locale != oldWidget.locale;
}
