# 문서 사이트

Firebase Hosting으로 배포되는 flutter_dsl 2.0 공식 문서입니다.

```
website/public/
  index.html   손으로 쓴 가이드 — 기능 설명, 측정된 성능, 마이그레이션 표
  api/         `dart doc` 산출물. .gitignore 대상이므로 배포 전에 생성해야 합니다.
```

## 배포

```bash
dart doc --output website/public/api .   # api/ 를 다시 만듭니다
firebase deploy --only hosting
```

`api/`는 커밋하지 않습니다 — 2.4MB의 생성물이고, 소스가 바뀌면 낡습니다.
배포 직전에 위 명령으로 다시 만드는 것이 유일하게 신뢰할 수 있는 방법입니다.

## 수치의 출처

`index.html`의 모든 숫자는 저장소의 테스트·벤치마크에서 측정된 값입니다. 고쳐야 할
일이 생기면 먼저 측정하고 그 다음 문서를 고치세요 — 이 패키지에서 문서가 틀린 적이
여러 번 있었고, 전부 측정 없이 쓴 주장이었습니다.

| 문서의 주장 | 출처 |
|---|---|
| 리빌드 0 / 20 / 1 | `test/responsive/rebuild_cost_test.dart` |
| ConstraintScope 계약 | `test/responsive/constraint_scope_rebuild_test.dart` |
| 노드 비용 표 | `test/styling/node_cost_test.dart` |
| 마이그레이션 표 등가성 | `test/responsive/migration_equivalence_test.dart` |
| 합성 프레임 시간 | `benchmark/responsive_rebuild_benchmark.dart` |
| 실제 앱 프레임 시간 | `example/benchmark/showcase_frame_cost.dart` |
