# One UI 9 for OnePlus Pad 3 (비공식 이식 기록)

갤럭시 탭용 One UI 9(Android 17)를 OnePlus Pad 3(OPD2415)에서 쓰기 위해 만든 스크립트와 기록입니다. OnePlus의 부트로더, 커널, 드라이버 파티션은 그대로 두고 `system`, `system_ext`, `product`만 바꿉니다.

**소스에는 펌웨어 이미지가 없습니다.** 직접 빌드하려면 두 회사의 펌웨어를 구해야 합니다. 펌웨어 이미지가 든 설치 파일은 저작권 때문에 소스에 넣지 않습니다.

Samsung, OnePlus, Google의 저작물이 들어 있으므로, 저장소를 공개로 바꾸기 전에 Release를 먼저 지워야 합니다.

| 폴더 | 내용 |
|---|---|
| `installer/` | Windows용 설치·복구 프로그램과 사용자 안내 |
| `build/` | 이미지 추출, 수정, 조립, 점검 스크립트 |
| `docs/` | 작업 순서, 기능 점검표, 배운 점 |

버전별 변경은 [체인지노트](CHANGELOG.md)에 있습니다.

## 주요 구성
- `build/build_ext.sh`, `build_final.sh`: `system_ext`에 수정 사항을 모아 이미지를 만듭니다
- `build/java/`: 삼성 설정을 Pad 3 하드웨어와 펜에 연결하는 코드
- `build/dbg/pad3.rc`, `pad3.cil`: 부팅 설정과 SELinux 규칙
- `build/fullcheck.sh`, `setsweep.sh`, `appsweep.sh`: 자동 점검

스크립트는 작업하던 PC의 폴더 구조(`/root/port`, `D:/oneui_port`)를 그대로 씁니다. 다른 PC에서는 경로를 고쳐야 합니다.

## 주의
- 설치하면 태블릿의 모든 데이터가 지워지고, 잘못되면 켜지지 않을 수 있습니다. 보증이 없습니다.
- 펌웨어 `OPD2415_17.0.0.103(EX01)` 한 대에서만 시험했습니다.
- 부트로더를 푼 상태와 검증 해제가 필요해 순정보다 보안이 약합니다.
- 되는 기능과 안 되는 기능은 [전체기능점검표](docs/전체기능점검표.md)에 있습니다. 이전 빌드의 기록은 [기능점검표](docs/기능점검표.md)입니다.
