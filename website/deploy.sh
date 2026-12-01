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
( cd website && flutter build web --release )

echo "==> API 레퍼런스 생성"
dart doc --output website/build/web/api .

echo "==> 결과"
du -sh website/build/web

echo
echo "배포 준비 완료. 공개하려면:"
echo "  firebase deploy --only hosting --project <PROJECT_ID>"
