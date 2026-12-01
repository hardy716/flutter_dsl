#!/usr/bin/env bash
# flutter_dsl 문서 사이트 빌드 + 배포.
#
# 두 산출물을 합칩니다: Flutter 웹 앱(가이드 + 라이브 데모)과 dart doc API
# 레퍼런스(/api/). 둘 다 .gitignore 대상이므로 배포 직전에 만드는 것이 유일하게
# 신뢰할 수 있는 방법입니다.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 패키지 검증"
flutter analyze
flutter test

echo "==> 문서 앱 검증"
( cd website && flutter analyze && flutter test )

echo "==> 문서 앱 웹 빌드"
# --pwa-strategy=none: service worker 를 만들지 않습니다.
#
# 기본값(offline-first)은 앱 셸을 CacheStorage 에 넣어두고 다음 방문에 그걸
# 먼저 보여줍니다. 오프라인에서 읽을 일이 없는 문서 사이트에서는 이득이 없고,
# 배포한 변경이 방문자에게 한 번의 리로드만큼 늦게 도착하는 비용만 남습니다.
# 실제로 2단 내비게이션 배포가 그렇게 묻혔습니다.
( cd website && flutter build web --release --pwa-strategy=none )

echo "==> 번들 URL 에 버전 도장"
# Flutter 웹 산출물은 파일명에 콘텐츠 해시가 없습니다 — 배포해도 index.html 은
# 늘 같은 flutter_bootstrap.js 를, 그건 늘 같은 main.dart.js 를 가리킵니다.
# 방문자의 브라우저에 그 이름들이 한 번 캐시되면 새 배포가 보이지 않습니다
# (2단 내비게이션 배포가 실제로 그렇게 묻혔습니다). no-cache 헤더로 재검증을
# 강제했지만, 그건 '다음부터'만 듣습니다 — 이미 들어간 캐시는 못 지웁니다.
#
# 빌드 내용의 해시를 쿼리로 붙여 URL 자체를 바꿉니다. 내용이 같으면 도장도
# 같으므로 불필요한 재다운로드는 생기지 않습니다.
STAMP=$(shasum -a 256 website/build/web/main.dart.js | cut -c1-12)
perl -pi -e "s{src=\"flutter_bootstrap\.js\"}{src=\"flutter_bootstrap.js?v=$STAMP\"}g" \
  website/build/web/index.html
perl -pi -e 's{"mainJsPath":"main\.dart\.js"}{"mainJsPath":"main.dart.js?v='"$STAMP"'"}g' \
  website/build/web/flutter_bootstrap.js
grep -q "src=\"flutter_bootstrap.js?v=$STAMP\"" website/build/web/index.html \
  || { echo "도장 실패: index.html"; exit 1; }
grep -q "main.dart.js?v=$STAMP" website/build/web/flutter_bootstrap.js \
  || { echo "도장 실패: flutter_bootstrap.js"; exit 1; }
echo "    v=$STAMP"

echo "==> API 레퍼런스 생성"
# 경고에서 멈춥니다. dart doc 은 해결되지 않은 참조를 경고로만 보고하고 0 으로
# 끝나므로, 그냥 두면 깨진 레퍼런스가 조용히 배포됩니다. 실제로 한 번 그랬습니다:
# ResponsiveStatefulWidget 의 문서가 [buildResponsive] 를 참조했는데 그 멤버는
# 그 클래스에 없고 — 없다는 사실 자체가 그 문단이 설명하려던 내용이었습니다.
dart doc --output website/build/web/api . 2>&1 | tee /tmp/flutter_dsl_dartdoc.log
if ! grep -q "Found 0 warnings and 0 errors" /tmp/flutter_dsl_dartdoc.log; then
  echo "dart doc 이 경고를 냈습니다. 위 로그를 확인하세요." >&2
  exit 1
fi

echo "==> 결과"
du -sh website/build/web

echo
echo "배포 준비 완료. 공개하려면:"
echo "  firebase deploy --only hosting --project <PROJECT_ID>"
