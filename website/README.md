# flutter_dsl 문서 사이트

Flutter로 만든 flutter_dsl 2.0 공식 문서입니다. Firebase Hosting으로 배포됩니다.

문서가 설명하는 패키지를 의존성으로 쓰기 때문에 **모든 예시가 실제로 동작합니다.**
좌측 내비게이션이 상주할지 드로어로 접힐지, 각 데모의 코드와 결과가 나란히 놓일지
위아래로 쌓일지도 `flutter_dsl`이 결정합니다 — 창 너비를 바꾸면 보입니다.

```
lib/
  main.dart          앱 · 반응형 셸 · 사이드바
  doc_widgets.dart   문서 구성 요소 (DocHeading · CodeBlock · Callout · LiveDemo · DocTable)
  sections.dart      반응형 기능 섹션 + 섹션 목록
  sections_api.dart  나머지 API 섹션 (텍스트 · 레이아웃 · 크기 · 장식 · 컬렉션 · 조건부 · 토큰)
test/
  docs_smoke_test.dart   모든 섹션 × 다섯 창 크기에서 예외 없이 렌더되는지
```

## 빌드 · 배포

```bash
./deploy.sh                                            # 검증 + 빌드 + API 생성
firebase deploy --only hosting --project <PROJECT_ID>  # 공개
```

`build/`는 `.gitignore` 대상입니다. Flutter 웹 출력 40MB와 dart doc 2.4MB를
커밋하는 대신 배포 직전에 만듭니다.

## 테스트가 실제 폰트를 로드하는 이유

위젯 테스트 기본 폰트는 모든 글자를 1em 정사각형으로 그려 문자열 폭을 약 2배로
만듭니다. 그 상태로 오버플로를 재면 멀쩡한 레이아웃이 깨진 것처럼 보입니다 — 실제로
이 작업에서 1400dp의 "36px 오버플로"가 그 허위였습니다. `docs_smoke_test.dart`는
SDK의 Roboto를 `setUpAll`에서 한 번 로드하고, 폰트를 못 찾으면 실패가 아니라 skip
합니다.

같은 테스트가 진짜 결함도 하나 잡았습니다: 400dp에서 앱바 타이틀 Row가 57px
넘쳤습니다. 메뉴 버튼·클래스 칩·아이콘 두 개와 폭을 다투기 때문입니다. 버전 배지가
`visibleFrom(WindowSize.medium)`으로 물러나도록 고쳤습니다.
