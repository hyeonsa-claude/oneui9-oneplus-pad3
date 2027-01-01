---
name: oneui-port-pad3
description: One UI 9 (Android 17) 시스템을 OnePlus Pad 3(OPD2415, erhai, SM8750)에 실험적으로 포팅·테스트할 때 사용. 기기 조사, 롤백 위험 확인, 백업, GSI 단계 검증, 펜 테스트 절차를 담고 있음.
---

# One UI 9 → OnePlus Pad 3 포팅 (실험용)

상태: 2026-12-30 정식 설치됨(순정 덮어씀). 이제 다시 시작해도 One UI로 켜짐. 최신 진행 상황은 PORTING_PLAN.md.

## 원칙

- OnePlus의 부트로더, 펌웨어, 커널, vendor, odm을 유지하고 system 계열(system, system_ext, product)만 교체한다.
- 삼성의 부트로더, 모뎀, TrustZone, 커널, vendor 이미지는 절대 플래시하지 않는다.
- 다음은 매번 사용자의 명시적 승인을 받는다: 파일 다운로드, 부트로더 언락, 데이터 초기화, 플래시.
- 유료·유출 EDL 도구나 익스플로잇 루팅은 사용하지 않는다.

## 중단 조건 (하나라도 해당하면 플래시 금지)

1. 모델이 OPD2415가 아니거나 정확한 빌드 번호를 모름
2. 현재 빌드의 ARB(롤백 방지) 인덱스를 확인하지 못함
3. 현재와 동일한 빌드·지역의 순정 펌웨어를 확보하지 못함
4. 사용자 데이터 백업을 사용자가 확인하지 않음
5. 플래시할 이미지에 현재보다 낮은 버전의 부트로더·펌웨어가 포함됨

부트로더 재잠금은 완전한 순정 상태를 확인하기 전에는 하지 않는다.

## 1단계: 읽기 전용 조사

```
adb devices -l
adb shell getprop
adb shell cat /proc/version
adb shell ls -l /dev/block/by-name
adb shell getevent -lp
adb shell dumpsys input
adb shell pm list features
adb shell cmd overlay list
```

특히 기록할 값: ro.build.display.id, ro.build.version.sdk, ro.vendor.api_level, ro.boot.slot_suffix,
ro.boot.flash.locked, ro.boot.verifiedbootstate, ro.treble.enabled, ro.boot.dynamic_partitions.

## 2단계: 기준점 확보

1. 순정 상태에서 터치, 펜, 키보드, 카메라, 소리, Wi-Fi, 충전, 절전을 시험해 기준표를 만든다.
2. 펜의 getevent 기록을 저장한다: BTN_TOOL_PEN, ABS_PRESSURE, ABS_TILT_X/Y, ABS_DISTANCE, 버튼.
3. 순정 이미지와 복구 절차를 준비하고, 복구 경로를 먼저 시험한다.

## 3단계: AOSP GSI로 먼저 검증

One UI보다 먼저 Android 17 arm64 GSI를 시험한다. 가능하면 재부팅 시 사라지는 DSU를 사용한다.
GSI가 부팅되지 않으면 One UI도 시도하지 않는다. 실패 원인은 vendor 호환성이므로 거기서 해결한다.

## 4단계: One UI 시스템 이식

베이스 후보는 용도가 다르다.

- 태블릿 UI: Galaxy Tab S11 (MediaTek). 태블릿 기능은 맞지만 SoC가 다르다.
- SoC: SM8750 갤럭시 폰 (Snapdragon 8 Elite). SoC는 맞지만 폰 UI다.

예상 작업: 삼성 전용 HAL 의존성 제거 또는 스텁 처리, SELinux 정책 조정, VINTF 매니페스트 조정,
화면·전원 오버레이 작성, super 파티션 용량 맞추기.

## 5단계: 펜

1. 커널 입력 이벤트 → 2. InputReader의 STYLUS 분류 → 3. 앱의 MotionEvent 필압·기울기 순서로 확인한다.
4. 그다음에만 Samsung Notes와 에어 커맨드를 시험한다.

일반 필기와 S Pen 전용 기능은 따로 판정한다. S Pen 전용 기능은 Wacom 하드웨어와 삼성 프레임워크에 의존한다.

## 판정

기능마다 정상 / 부분 / 실패 / 미시험 중 하나로 기록하고 근거(로그, 명령 출력)를 남긴다.
Samsung Pay, Knox, 보안 폴더, Samsung DeX, Widevine L1은 되는 것으로 가정하지 않는다.

## 실측 기록 (2026-12-29, 읽기 전용 조사)

- 모델 OPD2415, 유럽판(OPD2415EEA), 장치 OP6190L1, SM8750P
- 빌드 OPD2415_17.0.0.103(EX01), Android 17(SDK 37), 보안 패치 2026-10-01
- 커널 6.6.118-android15-8, 4K 페이지, arm64-v8a 전용(32비트 없음)
- ro.board.api_level 202404, first_api_level 35, Treble 지원, Virtual A/B, 현재 슬롯 _a
- 부트로더: 이미 언락됨(flash.locked=0, orange). 재잠금 금지
- 데이터: 461G 중 95G 사용 중. 초기화 전 백업 필수
- 펜: touchpanel_pen, InputReader에서 STYLUS로 분류. 필압 0~16383, 기울기 ±60, 버튼 2개, 호버는 0/1만
- 펜 블루투스: OnePlus Stylo 2 연결됨. 관리 앱 com.oplus.ipemanager
- 실제 필기 입력, 필압 변화는 아직 미시험
- ARB: 17.0.0.103의 값은 미확인. 커뮤니티 추적 자료는 16.0.3.500 이후를 ARB 1로 분류. 다운그레이드 금지

## 복구 펌웨어와 시험 이미지 (아직 내려받지 않음)

- 순정: OPD2415_17.0.0.103(EX01) 유럽판, 6.12GB, MD5 fde88e17629a02718ad9933503ee8c23
  - https://fwatlas.com/oneplus/oneplus-pad3/opd2415-17-0-0-103-ex01-opd2415-11-c-33-2330-202611050110-eu
  - MD5는 fwatlas와 Bartixxx32/OnePlus-antirollchecker 두 곳에서 일치. ARB 1로 기재됨
  - 글로벌판과 인도판은 MD5가 다르므로 섞지 않는다. 16.x는 다운그레이드이므로 쓰지 않는다
- 시험 부팅: aosp_arm64-exp-CP2A.260605.012-15430684-8e545e1e.zip (구글 공식, 954,207,230바이트)
  - SHA-256 8e545e1e1e977c3b43b4e54a3af463f3e7d1c3177b120e772138334e15f48f75
- 루트: KernelSU Next v1.0.9에서 su가 root 전환 후 무한 실행됨(CPU 점유). su 호출 금지, 루트 백업 불가
- 사용자 방침: 데이터 초기화 금지

## DSU 시험 부팅 준비 (2026-12-29)

- GSI SHA-256 확인됨, system.img는 raw 1,904,779,264바이트
- 태블릿 위치: /sdcard/Download/dsu_aosp17_system_raw.gz
- 실행 전 조건: 멈춘 su 정리를 위해 재부팅, 중요 파일 백업, 순정 펌웨어 확보와 MD5 확인
- 실행 명령(미시험):
  adb shell am start-activity -n com.android.dynsystem/com.android.dynsystem.VerificationActivity -a android.os.image.action.START_INSTALL -d file:///storage/emulated/0/Download/dsu_aosp17_system_raw.gz --el KEY_SYSTEM_SIZE 1904779264 --el KEY_USERDATA_SIZE 8589934592
- 주의: GSI 보안 패치(2026-06-05)가 기기(2026-10-01)보다 오래됨. 부팅 실패 원인이 될 수 있음

## DSU 시험 결과: Android 17 GSI (2026-12-29)

- 부팅 성공(CP2A.260605.012). 패치 날짜가 더 오래된 문제는 부팅을 막지 않음. SELinux Enforcing, 충돌 기록 없음
- 인식 확인: 120/144Hz, Wi-Fi 검색 25개, 블루투스 ON, 카메라 2개, 센서 28개, 스피커·마이크 장치
- 펜: STYLUS로 분류, PRESSURE와 TILT 축 있음. 실제 획 시험 결과는 아래에 기록
- 지문 기능(feature)은 GSI에서 보이지 않음
- 재시작 버튼은 DSU 알림을 펼쳐야 나타남. 시험 시스템에서는 USB 디버깅을 다시 켜야 함
- 사용자 방침 변경: 태블릿 초기화 허용, 선택지를 묻지 말고 진행
- 후면 카메라 촬영 성공(약 4.8MB JPEG 2장, /sdcard/Pictures). 전면 카메라, 실제 소리 출력, 녹음, Wi-Fi 접속은 미시험
- 펜 획 시험: 기록 대기 중(event6)

## One UI 단계의 전제

- vendor는 OnePlus 것을 유지. 필요한 것은 One UI 9 펌웨어의 system, product, system_ext뿐
- 펌웨어는 사용자가 직접 확보한 파일을 사용. 비공식 재배포본이나 임의 IMEI로 받지 않음
- 1차 후보: Galaxy Tab S9 Wi-Fi(SM-X710, Snapdragon, 태블릿 UI, One UI 9). 실제 포팅 성공 사례의 베이스
- 첫 시도는 플래시 없이 DSU로 부팅하고 logcat으로 막히는 지점을 찾음
- 삼성 외 기기 성공 사례 있음: Lenovo TB710FU 등. Pad 3용 공개본은 찾지 못함

## 펜 무반응 원인 (GSI)

- 증상: STYLUS 장치는 있으나 획을 그어도 커널 이벤트 0건. 시험 시스템의 블루투스 등록 기기 0개
- 원인(LineageOS android_hardware_oplus의 OplusPen 코드로 확인): 펜의 BLE 연결 후 시스템이 /proc/touchpanel/pencil_connected에 1을 써야 패널의 펜 감지가 켜짐
- 펜 정보는 /sys/devices/virtual/oplus_wireless/pencil (pencil_status, pencil_addr)에 나옴
- One UI 이식에도 같은 처리를 하는 작은 vendor 서비스와 SELinux 규칙이 필요

## 참고 사례에서 얻은 계획 (sffha/TB710FU-OneUI9, SM8650)

참고만 한다. 다른 기기용 이미지는 Pad 3에 절대 플래시하지 않는다.

- 바꾸는 것: system, product, system_ext. 기기 고유의 vendor, odm, 커널은 그대로 둔다 (우리 GSI 시험과 같은 구조)
- 용량: 참고 롬의 세 파티션 합계는 약 9.2GB. Pad 3의 super 용량을 먼저 확인하고, 첫 시험은 DSU로 한다
- 작업 순서
  1. 삼성 system 계열을 풀고 OnePlus vendor와 SELinux 정책을 합쳐 컴파일 오류 0을 확인
  2. 기기 속성, 화면 주사율, 밝기 설정을 Pad 3 값으로 교체
  3. DSU 부팅 후 logcat으로 크래시를 하나씩 해결
  4. 펜: BLE 연결 시 pencil_connected를 켜는 서비스 추가, 그다음 호버와 에어 커맨드
  5. 소리, 카메라, 충전, 화면 색상 조정
- 주의: 지문 기능 선언을 지우면 SystemUI가 죽을 수 있음. init 속성 트리거가 서로를 호출하면 CPU 과열 발생
- 해당 사례도 지문과 얼굴 인식은 미지원. 다른 기기 후기에는 펜이 안 된 경우도, 정상인 경우도 있음

## 부팅까지의 교훈 (2026-12-29, 빌드 1~8)
진행 기록은 PORTING_PLAN.md. 최종 이미지에는 scripts/dbg/pad3.rc, pad3usb.rc, pad3.cil의 내용이 필요하고 pad3dbg*, pad3test.rc는 시험용이다.
- 반복: `build_ext.sh <scripts> N` -> `auto.sh N <태블릿의 이전 zip>` -> `bootlog.sh`. 로그 수신은 `serial_log.ps1`, 루트 명령은 `rsh.sh [초] < 스크립트`.
- 부팅이 멈추면 재설치 전에 rsh.sh로 살아 있는 상태에서 고쳐보고, 확인된 것만 이미지에 넣는다. `/dev/pad3hold`를 만들면 자동 재부팅이 멈춘다.
- services.jar의 classes.dex는 dex 041 컨테이너라 두 묶음이다. smali 3.0.10으로 `classes.dex/0`, `/1`을 따로 풀고 `-a 34`로 조립한다. 041로 조립하면 헤더 크기가 안 맞아 거부된다.
- KernelSU `su`는 멈추므로 호출하지 않는다.

## 소리 시험 안전 규칙 (사고 후 추가)
- 시험음으로 사용자의 귀를 아프게 한 적이 있다. 형식 오류 잡음은 음량 설정과 무관하게 최대 크기로 나온다.
- 디지털 신호가 정상임을 확인하기 전에는 0이 아닌 소리를 스피커, 이어폰, 블루투스로 재생하지 않는다. "로그에 오류가 없다"는 근거가 아니다.
- 그전까지 이미지에는 앰프를 잠근 mixer_paths.xml을 넣는다. 이 잠금은 스피커만 막고 이어폰은 막지 못한다.
- aw_dev_N_volume 값으로 줄이는 방법은 효과가 확인되지 않았다. 마이크 녹음에 안 잡혀도 사용자는 크게 들었을 수 있다.
- 소리를 처음 켤 때는 사용자에게 먼저 알리고 답을 받은 뒤에 한다.
- 무음 검사 방법: 앰프를 잠근 이미지에서 `scripts/fmqrun.sh`(음악 경로)로 시험 신호를 흘리고 audioserver와 HAL의 공유 버퍼를 덤프해 `scripts/fmq.py`로 형식과 순도를 본다. 커널 로그의 `aw882xx_start_pa: start success`가 0회인지 함께 확인한다.
- 태블릿 셸(mksh)은 32비트 계산만 한다. 메모리 주소는 페이지 번호로 바꿔 계산한다.

## 카메라 시험
- 사진 시험은 `shots.sh`(전면·후면 각 2장). 파일이 생기는 시간, 밝기, 초점거리(전면 2.75, 후면 3.39)만 재고 **사진은 열어보지 않는다**
- 앱 데이터를 지운 뒤 첫 실행에는 위치 태그 안내창이 촬영 버튼을 가린다. 첫 촬영 실패를 버그로 보지 말 것
- `dumpsys media.camera`를 `grep -q`나 `head`로 바로 넘기지 말 것. 파이프가 먼저 닫히면 OnePlus 카메라 provider가 SIGPIPE로 죽는다. 파일로 저장한 뒤 읽는다
- 카메라 앱 수정은 `campatch.sh` -> `camproc.py`(사진 처리기), `campartial.py`(초점·노출 상태)
- 이미지를 설치하기 전에 `amplock.sh`로 켜지는 앰프가 0개인지 확인한다
- 동영상 시험은 `video.sh`. 녹화 중에는 uiautomator가 동작하지 않으니 뒤로 가기 키로 녹화를 끝낸다. 시험 영상은 재지만 하고 지운다
- 화면을 누르기 전에 앞에 있는 앱이 카메라인지 확인한다. 뒤에 삼성 초기 설정의 약관 화면이 있으며, **약관 동의는 절대 대신 누르지 않는다**
- 스피커 시험은 `gate.sh live "2 1 3 5 6"`처럼 앰프 번호를 주어 하나씩. 매번 사용자 동의와 거리 확인이 먼저다

## 빌드 규칙 (test15 실패에서 배움)

- WSL 작업 폴더의 파일을 `sed -i`로 고치면 SELinux 라벨이 사라진다. service_contexts가 라벨을 잃으면 부팅이 멈춘다. relabel.sh 검사를 빼지 않는다.
- 감시 장치(pad3dog)는 servicemanager보다 먼저, early-init에서 시작해야 한다. test15에서는 on init에 있어 시작하지 못했고 손으로 강제 재시작해야 했다. test16부터 옮김(실제 작동은 미확인).
- 앱이 보는 기기 정보는 system_ext/etc/build.prop의 pad3 identity 블록에서 정한다.

## 설정·성능 검증 (test17~19에서 배움)

- 설정 화면이 안 죽는다고 기능이 되는 것은 아니다. 삼성 설정은 `/sys/class/mdnie`, `/sys/class/sec`, `/efs`, `batt_full_capacity` 같은 삼성 전용 노드에 값을 쓰고 조용히 실패한다. 값을 바꾼 뒤 **Pad 3 하드웨어 값이 변하는지** 확인한다.
- 연결 코드는 `scripts/java/com/android/server/health/Pad3Hw.java`(Java로 작성, patch_services.py가 javac -> D8 -> smali로 합침). 시험은 `hwset.sh`.
- 화면 값만 `settings put`으로 바꾸면 불리지 않는 기능이 있다(편안하게 화면 보기의 수동 색온도는 설정 앱이 직접 호출). 그런 것은 실제 설정 화면을 눌러 본다.
- `setsweep.sh`: 설정 화면을 전부 열어 충돌 확인. `swtest.py <action...>`: 화면의 스위치를 눌러 켜짐·꺼짐이 유지되는지 확인. 디버깅, 보안 차단, 위치, 동의 스위치는 건너뛴다.
- `bench.sh <tag>`(CPU, GPU, 메모리, 저장소, 커널 설정값), `perf_sys.sh <tag>`(주사율, 프레임)를 순정과 One UI에서 똑같이 돌려 비교한다. 순정 측정은 설치를 시작하기 전에 한다.
- `logsum.sh`: 충돌, 재시작하는 서비스, 거부된 접근, 가장 많이 반복된 오류 요약.
- services.jar나 앱을 바꾸면 원본 .odex가 맞지 않아 컴파일 안 된 채로 돈다. `dexrun.sh <jar>`로 태블릿에서 컴파일해 이미지에 넣고 downloads/oat.md5를 고친다. BOOTCLASSPATH는 DEX2OATBOOTCLASSPATH가 아니라 전체 목록을 쓴다.
- q.sh의 루트 셸은 다른 마운트 공간에 있어 /apex가 안 보인다. `nsenter -t $(pidof system_server) -m`으로 들어간다.
- 컴파일 확인은 dex2oat 성공이 아니라 **부팅 후** `/proc/$(pidof system_server)/maps`의 `r-xp ... .odex` 목록으로 한다. `--app-image-file`로 만든 odex는 같은 때 만든 .art가 없으면 실행되지 않는다. services.jar의 합산 CRC는 patch_services.py가 원본과 같게 맞춘다.
- `crawl.py [분류 정규식]`: 사용자처럼 설정 메뉴를 순회. 가로 화면 높이는 2400이라 스와이프 y는 2000 이하로. "되돌아오지 않음"은 확인 창(보조 메뉴)이나 같은 이름의 앱 때문일 수 있으니 화면을 찍어 본다. 검사 뒤에는 접근성 서비스, 알림 권한, 입력기를 원래대로 돌린다.
- `spkall.sh` 뒤에는 앰프가 다시 잠겼는지 꼭 확인한다. `nsenter -t 1 -m -- 명령`처럼 `--`가 없으면 옵션을 nsenter가 가로채 잠금이 실패한다.
- 소리 효과는 게임용 저지연 경로에는 걸리지 않는다. 음악 경로(`outs.sh "1 0 0"`)로 잰다.
- test22부터 스피커 잠금이 풀려 있다(`scripts/dbg/speakers_ok`). 소리 점검은 `spk_free.sh`만 쓴다: 임시 잠금으로 신호를 먼저 검사하고, 깨끗할 때만 작은 소리를 낸다. `gate.sh`, `spkall.sh`, `outs.sh`, `playvid.sh`는 잠긴 빌드를 전제로 하므로 그대로 쓰지 않는다. 새로 설치하면 `hush.sh`로 음량부터 낮춘다.

## 펜 연결 코드 (test23부터)
- `Pad3Pen.java`(services.jar)가 LineageOS packages/Pen과 같은 규약으로 동작. 로그 태그 `Pad3Pen`
- 순서: attached -> pairing 또는 waiting for the pen -> link up -> services -> panel callback registered -> pen ready -> pen data
- 펜은 붙이는 순간에만 광고하므로 페어링 시험에는 떼었다 붙이는 동작이 필요. 셸은 pencil sysfs를 읽을 수 없음(q.sh 사용)

## 한국 설정과 삼성 앱 (test26부터)
- 원본 펌웨어는 한국판(KOO). CSC(`prism`, `optics`)와 삼성노트 등 앱 묶음은 시스템 이미지가 아니라 CSC_OXM과 AP의 `userdata.img`(`pdp_bkup/*.zip`)에 있다. `scripts/kr.sh`가 `system_ext/pad3`에 넣고 `pad3.rc`가 bind한다.
- 앱은 데이터가 빈 첫 부팅에만 등록된다. adb 설치(`REJECTED_BY_BUILDTYPE`)와 실행 중 `/data/app` 복사는 안 된다. 첫 부팅은 약 70초.
- 점검: `appsweep.sh`(삼성 앱 실행), `kapps.sh`(한글 입력), `penwrite.sh x y 크기`(가짜 펜으로 "가나다"), `setsweep.sh`(설정 349개).
- 소리 점검 전에 잠금 화면이 풀려 있어야 한다. 안 그러면 재생이 안 되어 검사가 거부된다.
- 삼성 약관, 계정 로그인, 위치 권한은 사용자가 직접 한다. 누르지 말 것.

## 데이터 유지 재시작·업데이트와 앱 코드 수정 (test28~33에서 배움)
- One UI → One UI 재시작은 `scripts/oneui_reboot.sh`(`gsi_tool enable -s` 후 재부팅). 데이터, Wi-Fi, 펜 연결 유지. 순정에서도 root 없이 가능
- 이미지 교체는 `scripts/swap.sh N`(크기가 정확히 1991708672여야 함, 데이터 유지). One UI가 정상 동작 중일 때만 가능. 순정에서는 `auto.sh` 전체 설치뿐이고 One UI 데이터가 지워짐
- One UI의 /data 최상위에 폴더를 손으로 만들지 말 것. init의 mkdir가 암호화 정책 오류로 실패해 리커버리로 감. 필요하면 rc에 `encryption=None`
- 함수를 `return-void`로 비울 때 첫 명령이 2~3칸이면 나머지를 nop으로 채울 것. 남은 조각 때문에 ART가 클래스 전체를 거부함(test32: sdhms 반복 충돌 → 안전장치 재시작 → 순정). 우연히 통과할 수도 있으니 배포 전 `scripts/vercheck.sh`로 실제 검증기에 통과시키고, 고장 난 표본이 BAD로 나오는지도 확인
- 앱이 반복 충돌하면 안전장치(RescueParty)가 단계를 올려 리커버리의 초기화 화면까지 갈 수 있음. 그 빌드를 그대로 다시 켜지 말 것
- 카메라 앱을 바꾸면 `dexrun.sh <services.jar> <cam.apk>`로 다시 컴파일하고 `downloads/oat.md5` 갱신
- 새로 설치한 뒤 첫 구글 등록은 Wi-Fi 연결 전에 실패하고 2시간 미뤄짐. 그동안 푸시가 `AUTHENTICATION_FAILED`로 실패하므로, Wi-Fi 연결 후 `scripts/google_register.sh`를 한 번 실행하고 `id set: 1` 확인
- 이 기기에 없는 삼성 보안 부품을 찾는 서비스는 숨기지 말고 "지원하지 않음" 오류로 답하게 한다(`Pad3Hw.noAttest`). 숨기면 앱이 죽고, 그냥 두면 keystore2가 죽는다. 계정 로그인 뒤에 `dmesg | grep "received SIGABRT"`로 확인.
- `com.wssyncmldm`, `com.sec.android.soagent`(삼성 펌웨어 업데이트)는 항상 꺼져 있어야 한다. `pm list packages -d`로 확인.

## 정식 설치 (2026-12-30에 배움)
- 이미지: `build_final.sh <scripts> system|product|system_ext [dbg]`. dbg는 부팅 로그와 시리얼 루트 셸이 있는 진단용. 설치 `swapfinal.sh`, 복구 `restore_stock.sh`
- USB 모드: 18D1:D00D = 부트로더 fastboot(드라이버가 안 붙으면 `bindfb.ps1`), 18D1:4EE0 = fastbootd, 1D6B:0105 = 진단용 시리얼
- 로고에서 멈추면: 전원+볼륨 위를 계속 눌러 fastboot 화면 → `fastboot reboot fastboot` → 진단용 system_ext → 시리얼 로그. 진단용이 들어 있으면 버튼 없이 misc에 boot-fastboot를 써서 fastbootd로 갈 수 있음
- DSU 통과가 정식 설치 성공을 뜻하지 않음. metadata, vold의 새 데이터 생성, frp 경로는 정식 설치에서만 드러남. 설치 전에 삼성 경로(`/dev/block/persistent` 등)가 실제로 있는지 확인할 것
- metadata는 erase하지 말고 `format:f2fs`
- 초기화 뒤 Wi-Fi가 연결되기 전에 첫 Google 등록이 실패하면 약 2시간 기다리며 푸시가 안 됨. 루트 셸이 없는 정식 설치본에서는 **계정이 0개일 때만** `pm clear com.google.android.gms` 후 `am broadcast -a android.server.checkin.CHECKIN_NOW -p com.google.android.gms`
- `kapps.sh`는 키보드가 한글 상태여야 통과함(새 설치 직후에는 영문. `htype.py`의 `~`가 한/영 키). 연락처는 첫 실행 안내 창을 먼저 닫아야 함
- 점검 뒤 `cmd window user-rotation free`, `svc power stayon false`로 되돌릴 것

## 최종본 작업에서 배운 것 (2026-12-30 밤)
- Git Bash에서 `MSYS_NO_PATHCONV=1`이면 `adb push /d/...`가 조용히 실패한다. 예전 jar가 컴파일되어 zygote가 반복 중단했다. `cygpath -m`을 쓰고 해시를 비교할 것. `oatsha.py`가 jar와 odex가 맞는지 검사하며 `build_ext.sh`도 이를 강제한다
- 로고에서 멈춘 진단용 빌드에서는 `rsh.sh`(시리얼)로 `reboot fastboot`를 보내고 이전 이미지를 `swapfinal.sh`로 넣는다. 루트 없는 빌드에서도 `dexuser.sh`로 컴파일할 수 있다
- mdnie `mode`: 4 = 선명한 화면, 0 = 자연스러운 화면. `DisplayTransformManager.setDisplayColor(0,0)`이면 HWC가 sRGB 모드로 바뀐다
- 처리 속도 설정은 `enhanced_processing` 0/1/2. 최저 속도만 올리고 최고 속도와 발열 제어는 건드리지 않는다
- 돌비 조율 파일은 삼성 vendor에만 있다. `libprofileparamstorage.so`의 경로를 같은 길이로 바꿔 system_ext에서 읽게 했다. 측정은 `dolbytest.sh`(스피커 임시 잠금) 뒤 `dolbyui.sh`, `dolbyloud.sh`. 매개변수만 보내면 켜지지 않으니 삼성 화면의 스위치를 쓴다. 잠금은 재시작하면 풀린다
- 에어 액션(`spen_air_action`)은 삼성 S펜 전용. 켜져 있으면 AirCommand가 S펜을 끝없이 검색한다. `settings put system spen_air_action 0`이면 바로 멈추고 유지된다. 앱을 force-stop하지 말 것(멈춤 상태가 되어 `pm unstop`이 필요). 배포본에서는 floating_feature의 `SUPPORT_BLE_SPEN`을 빼는 것이 후보(미시험)

## 전체 로그 점검 (2026-12-31)
- 루트 없는 최종본의 bugreport에는 커널 로그가 앞부분만 들어 있다. 전체는 `swapfinal.sh finaldbg system_ext` -> `q.sh`로 dmesg -> `kshape.py` -> `swapfinal.sh final system_ext`(데이터 유지). swapfinal에는 120초 가까이 주고 도중에 끊지 말 것
- 화면 자동 점검 때는 오류 창을 숨겨야 한다(`hide_error_dialogs`). 결과의 창 이름이 모두 같은 앱 이름뿐이면 점검이 막힌 것이다
- 순정 그대로인 커널과 드라이버가 내는 메시지(순정 부팅 로그와 직접 비교하지는 않음): BPF Invalid name_offset, touchpanel/novatek 재시도, aw882xx 기본값, OPLUS_CHG, spmi WARNING, 1단계 fsck.f2fs 없음, 시험용 모듈 로드

## v1.1에서 배운 점 (2026-12-31)
- objdump의 PLT 이름은 어긋날 수 있다. 라이브러리의 호출 지점을 고칠 때는 GOT 재배치로 어떤 함수인지 확인할 것(한 번 strlen을 고칠 뻔했다)
- `BattUtils`의 노드 읽기를 막을 때 `batt_full_capacity`(배터리 보호)는 제외해야 한다
- 커버 시험: uinput 스위치와 센서 주입은 되지 않는다. 진단 빌드에만 임시 설정값 감시를 넣어 `notifyCoverSwitchStateChanged`를 부르고, 끝나면 코드를 지울 것
- `setsweep.sh`: `/data/local/tmp/act2.txt`를 읽는다. `settings.panel.*`은 빼고 돌릴 것. 패널이 계속 떠서 뒤의 화면을 가린다
- `loudcheck.sh`: 돌비가 켜져 있으면 작은 소리가 커져 첫 기준에 걸린다. 더 작은 시험음을 `WAV=`로 준다. 중간에 실패하면 잠금이 겹치므로 태블릿을 재시작한 뒤 다시 할 것
- 시험이 끝나면 `svc power stayon false`, `cmd window user-rotation free`, 음량을 되돌릴 것
- 저장소가 공개일 수 있다. 펌웨어가 든 릴리즈는 초안으로만 올리고 게시는 사용자가 정한다
- 순정 기능 대조는 세 곳을 본다: oplus-services smali의 `/proc`·`/sys` 쓰기, `my_product` 설정 XML, 순정 앱 smali의 BLE UUID. 순정 설정 메뉴에만 있는 스위치(예: `otg_switch`)는 One UI에서 꺼진 채 남는다.

## 카메라와 코덱에서 배운 점 (2026-12-31 저녁)
- OnePlus 카메라 드라이버는 퀄컴 `iso_exp_priority`, `manualWB` 항목을 무시한다. ISO는 촬영 요청만 AE OFF + 감도 + 노출 시간, 색온도는 AWB OFF + TRANSFORM_MATRIX + 직접 계산한 이득값으로 넣는다
- 삼성 카메라 앱의 충돌은 대부분 삼성 전용 카메라 정보가 null인 것이다. 화면을 여는 것만으로는 안 드러난다. 초점 누르기, 필터 고르기까지 할 것(`camtouch.sh`, `cammenu.sh`)
- 어두운 곳에서는 사진 색 대신 이득값을 볼 것. `Pad3Cam.DEBUG = true`면 30프레임마다 로그가 나온다(최종본에서는 false)
- `dumpsys media.camera`를 `head`로 자르지 말 것. 드라이버가 SIGPIPE로 죽는다. 파일로 받을 것
- 코덱 별칭: vendor XML이 아니라 `/apex/com.android.media.swcodec/etc/media_codecs.xml`에 넣어야 한다. `dumpsys media.player`로 확인
- system_server 코드에서 `android.app.ContextImpl` 메서드를 직접 부르지 말고 `Context`로 받을 것
- 진단 셸에서 앱 화면 기준의 마운트를 보려면 `nsenter -t <mediaserver64 pid> -m --`
- 삼성 앱이 충돌 기록 없이 바로 닫히면 앱 스스로 `finish`한 것이다. 버튼을 누른 직후의 그 앱 로그를 볼 것(동영상 편집기: `Chipset info is UNKNOWN`)

## 다른 포팅 버그 대조에서 배운 것 (v1.3 이후)
- 삼성 코드는 칩 이름이 정확히 `SM8750`일 때만 맞음. 이 기기는 `SM8750P`. 라이브러리에서 속성 이름을 `ro.pad3.chip`으로 바꿔 해결
- 밝기는 느낌이 아니라 `bri_measure.sh`로 단계별 니트를 재서 확인
- 외부 프로그램이 로그 없이 실패하면 SELinux의 capability(setgid 등)부터 의심. dontaudit이라 기록이 없음
- `/system/bin` 파일을 bind로 바꿀 때는 해당 레이블에 init의 mounton 허용이 필요
- `SET_ALARM` 인텐트는 알람을 바로 저장한다. 시험에 쓰지 말고, 끝낼 때 `dumpsys alarm | grep clockpackage.alarm.EXPLICIT`로 남은 알람이 없는지 확인한다
- vendor를 바꾸면 삼성 vendor의 build.prop 값도 사라진다. 기본 소리 이름(`ro.config.*`)은 system_ext에 다시 넣는다
- 소리 점검은 "경로가 있는지"로 끝내지 말 것. 앱이 받는 버퍼 크기와 실제로 재생된 프레임 수를 `dumpsys media.audio_flinger`로 본다. 무음 시험 도구는 `build/audiotest/`
- 이미지에 쓰이는 코드가 정적으로 포함돼 있는지 먼저 볼 것(audioserver의 AudioFlinger)
