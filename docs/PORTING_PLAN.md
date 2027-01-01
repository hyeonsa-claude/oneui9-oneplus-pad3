# Pad 3 One UI 9 이식 작업 순서

상태: [x] 완료, [ ] 예정, [!] 막힘

## 완료
- [x] 기기 조사: OPD2415 유럽판, 17.0.0.103, 부트로더 언락됨
- [x] Android 17 GSI를 DSU로 부팅, Wi-Fi 검색과 후면 카메라 확인
- [x] 펜 무반응 원인 후보 확인: pencil_connected가 켜지지 않음 (GSI에서 20분 기록, 커널 이벤트 0건)

## 1. 펌웨어 검사
- [x] SM-X710, X710XXS6FZL2, Android 17, super 이미지 있음
- [x] D:/oneui_port/x710에 추출. system 7,395,647,488 / product 1,642,647,552 / system_ext 195,219,456바이트 (합계 9.23GB, erofs)

## 2. 빌드 환경
- [x] WSL2 Ubuntu 26.04, erofs-utils, secilc, avbtool 준비 (작업 폴더 /root/port)

## 3. 기준 자료 확보
- [x] Pad 3 순정 펌웨어: D:/oneui_port/pad3/OPD2415_17.0.0.103_EU.zip
      MD5 fde88e17629a02718ad9933503ee8c23 일치, 설치된 빌드와 fingerprint 동일, 전체(full) OTA
- [x] 동적 파티션 한도 11,707,277,312바이트
      One UI 3개 9,233,514,496 + OnePlus vendor/odm/dlkm 1,700,532,224 = 10,934,046,720 (여유 약 737MB, 한 슬롯만)
      my_* 파티션은 넣지 않는 계산. vendor/odm이 my_*에 의존하는지 확인 필요
- [x] payload.bin에서 21개 파티션 추출, SHA-256 모두 일치

## 4. 첫 이미지 (test1)
- [x] 삼성 system, product, system_ext 압축 해제, 파일 capability 복원
- [x] SELinux: 202404 매핑 사용, 누락 속성 244개와 OnePlus 공개 이름 117개 보정 -> secilc 통과(neverallow 검사는 생략)
- [x] perfmond의 critical 해제, 초기 설정 화면 생략
- [x] 시험용: 이 PC의 ADB 키를 /product/etc/security/adb_keys에 등록. 정식판에서는 반드시 제거
- [x] 시험 키로 AVB 서명, D:/oneui_port/build1/oneui9_pad3_test1.zip
- [x] 화면과 기기 속성: 주사율은 평소 120 Hz(순정과 같음), 지정 앱에서는 144 Hz(아래 "추가 점검"), 속성은 갤럭시탭으로 맞춤
- 참고: OnePlus에 없는 삼성 전용 HAL이 많음(sysinput, displayquality, vaultkeeper 등). 부팅 정지 원인 1순위

## 5. 시험 반복
한 번 반복: `build_ext.sh <scripts> N` -> `auto.sh N <이전 zip>` -> `bootlog.sh`. system/product는 다시 만들지 않고 system_ext만 교체
- [x] test1: 부트로더 경고 화면에서 멈춤, 로그 없음
- [x] test2: 초기 USB 시리얼 로그 성공. vold가 security.fbe.global_de 설정과 netlink를 거부당해 init이 매번 대기 -> 삼성 vendor 정책 중 플랫폼 타입 규칙 5,291개를 system_ext로 옮김
- [x] test3: vold 통과. composer가 libdolbyclstc.so에서 SIGBUS (삼성 jemalloc은 힙을 0으로 채우지 않음) -> opt_zero를 켠 libc를 bind mount
- [x] test4: 삼성 부팅 애니메이션 표시, PackageManager 스캔. BatteryService가 ISehHealth 부재로 NPE 반복 -> 표준 IHealth를 이어주는 Pad3HealthBridge 추가
- [x] test5: 내가 조립한 services.jar의 dex 버전(041)과 헤더 크기(0x70)가 안 맞아 거부됨 -> dex 040으로 출력, 순정에서 dexdump 검사 추가
- [x] test6: 배터리 문제 해결, system_server 유지. 소리 서비스에서 멈춤
- [x] test7: USB 루트 셸(rsh.sh)을 추가해 실시간으로 조사. **sys.boot_completed=1 최초 달성** (실행 중에 아래 두 가지를 손으로 고친 뒤)
      - 삼성 system에 /system/lib/modules -> /system_dlkm/lib/modules 링크가 없어 rfkill -> btpower -> 블루투스 오디오 코덱 -> 사운드카드가 연쇄 실패
      - 공간 음향(spatializer) 출력 스레드가 audioserver 시작 중 교착 -> audio_module_config_primary.xml에서 제거
      - 부팅 후 USB가 안 켜짐: 삼성이 init.usb.configfs.rc를 주석 처리하고 자기 vendor로 옮김 -> 순정 규칙을 pad3usb.rc로 추가
- [x] test8: 손대지 않고 부팅, 부팅 후 ADB 동작. 삼성 전용 사용자 계정, audio_effects_sec.xml 누락 확인
- [x] test9: 위 누락 보완, 기기 관리 서비스 안정. themecenter 충돌만 남음
      - 삼성 audioserver는 deep buffer 출력에 협상 형식과 상관없이 항상 8.24(32비트)로 쓴다. 공유 버퍼를 덤프해 확인
      - OnePlus 설정은 24비트 packed만 알려서 최대 크기 잡음이 됐다. 16비트로 바꾼 test10도 틀린 수정이었다
      - 삼성 원본 vendor 설정처럼 deep_buffer_out을 FIXED_Q_8_24로 맞추니 좌우 채널 모두 깨끗한 1000 Hz. low_latency_out은 16비트로 정상, 음량 설정도 반영됨
      - 스피커로 실제 들어보는 확인은 아직. 사용자가 동의하기 전까지 앰프 잠금 유지
      - 미검사 출력: mmap, direct, offload, 블루투스, 이어폰, USB
- [x] test10: 스피커 앰프 잠금 확인(재생 중 전원 거부), 테마 앱 충돌 해결, 후면 사진 저장, 전면 미리보기
- [x] test11: 손대지 않고 부팅. 8.24 출력 형식 반영, 무음 검사에서 좌우 모두 깨끗한 1 kHz, 앰프는 잠긴 채
- [x] 전면 카메라가 사진을 저장하지 못하던 원인: 삼성 앱은 센서가 DYNAMIC_SHOT_INFO(삼성 HAL 전용)를 지원할 때만 사진 처리기를 만든다. 전면 뷰티 경로는 처리기가 없으면 사진을 조용히 버린다 -> 항상 만들고 해제하게 수정(camproc.py)
- [x] 촬영마다 5초 지연 원인: 부분 결과(partialResultCount=2) 경로로는 초점·노출 상태가 앱에 오지 않아 제한 시간을 다 채운다 -> 전체 결과에서 받게 수정(campartial.py). 전면·후면 모두 약 1초
- [x] test12: 손대지 않고 부팅, 충돌 없음, 앰프 잠금 유지. 전면·후면 사진 저장 약 1초 확인
- [x] 사용자 동의 후 스피커 1개(aw_dev_0)를 약 1초 켬. 직전 신호 -51 dBFS, 순수 1 kHz. 앰프 시작 1회 후 다시 잠금. 사용자: 안 들림. 사용자 동의 후 -39 dBFS로 한 번 더 켬. **사용자: 작고 깨끗함** -> 8.24 수정이 실제 스피커(aw_dev_0)에서도 맞음. 나머지 1,2,3,5,6은 미확인
      - 절차는 `gate.sh live`. 신호 검사(`quietgate.py`)를 통과해야 앰프를 켠다. 이 기기의 tinymix는 `tinymix -D 0 <이름> <값>` 형식이고 `set`을 쓰면 조용히 실패한다
- [x] 동영상 녹화가 시작되지 않던 원인: 삼성 전용 availableVideoConfigurations 목록이 없어 모든 크기가 거부됨 -> 드라이버가 지원하는 크기를 넣음(camvideo.py). 전면·후면 6초 영상 저장, 약 30fps, 소리 트랙 포함(영상과 소리 내용은 확인하지 않음). 4K와 1728x1080은 미시험
- [x] test13: 손대지 않고 부팅. 전면·후면 사진과 동영상 저장 확인
- [x] 스피커 6개를 하나씩 1초 켜고 태블릿 마이크로 측정(gate.sh live + mic.py, 사람이 들은 것은 0번뿐)
      - 1 kHz -39 dBFS: 0번 왜곡 0.3%, 1번 0.1%, 2번 0.6%, 3번 1.5%. 5번, 6번은 이 음높이에서 검출 안 됨
      - 4 kHz -42 dBFS: 5번 0.1%, 6번 0.0%. 5번과 6번은 고음용으로 추정
- [x] 다른 출력의 신호(앰프 잠금): 게임(FAST), 알림음(FAST), 통화(VOIP) 모두 16비트로 형식이 맞고 깨끗함. 96 kHz 24비트 WAV는 deep buffer로 나가며 정상
- [x] 펜 경로: 실제 펜 장치 노드에 가짜 필기를 넣어 필압(0.69), 선 표시, 버튼 -> 에어 커맨드 실행, 펜 감지 확인. **진짜 펜으로 쓰는 확인은 아직**
- [x] 순정과 기능 비교: 순정에도 지문 센서, GPS, 진동 기능 표시가 없음. 이 셋은 이식에서 빠진 것이 아님. One UI만 지문이 있다고 표시함 -> test16에서 제거
- [x] 하드웨어 디코더로 영상 재생, Wi-Fi 검색(35개), 블루투스 켜짐, 센서 목록 확인. 접속, 연결, 센서 값은 미확인
- [x] 절전: USB 케이블이 꽂혀 있으면 커널의 충전 잠금 때문에 깊은 절전에 들어가지 않음. 화면 끄고 켜기만 확인
- [x] test14: 갤럭시탭 S9 정보(samsung / SM-X710 / gts9wifi)로 표시. 이 상태에서 카메라 정상
- [x] keystore2가 부팅마다 두 번 죽던 원인: 삼성 인증 서비스가 없는 ISehKeyMintExtension을 찾다가 abort. 확인된 호출자는 uid 5009(Samsung Cloud) -> samsungattestation, securekeygeneration 서비스를 숨김(test16에서 시험)
- [!] test15: 부팅 실패. `sed -i`가 system_ext_service_contexts의 SELinux 라벨을 지움(내 실수) -> relabel.sh가 빌드마다 라벨을 복구하고, 빠진 파일이 있으면 빌드를 멈춤
- [!] test16: 지문 기능 표시를 숨기자 SystemUI가 FingerprintManager 없음으로 반복 충돌 -> 기능 표시는 두고 화면 내 지문 설정만 숨김
- [x] test17: 손대지 않고 부팅. 앱 충돌 없음, keystore2 재시작 없음
- [x] 설정 화면 349개를 am start로 열어 봄: 충돌 2개. APN_SETTINGS(이동통신 없는 기기), ACTION_APP_NOTIFICATION_REDACTION(초기 설정용 화면 테마 필요). 둘 다 일반 메뉴에서 들어가는 화면이 아니라 그대로 둠
- [x] 순정과 같은 방법으로 측정(bench.sh, ktune): CPU 단일 17868/17345, 8스레드 89408/91121, GPU 167/167 frames/s(One UI/순정). 스크롤은 둘 다 120 Hz
      - (정정) 순정은 평소 120 Hz지만, 지정된 앱 68개에서는 펜이 연결돼 있지 않을 때 144 Hz를 씀 -> `Pad3Rate.java`로 옮김
      - 커널 설정 차이는 CPU 최대 클록뿐. 순정 2.92/3.51 GHz, One UI 3.53/4.32 GHz. 부하 중 발열 제한은 같은 값(2.4 GHz대)
      - 저장소 읽기 2.5 GB/s, 순정 3.2 GB/s. DSU가 /data 안의 파일로 도는 영향으로 추정, 미확인
- [x] test18: 순정처럼 zram 12 GB(lz4). services.jar와 카메라를 미리 컴파일해 넣음(교체본은 그전까지 컴파일 안 된 상태로 돌고 있었음). 삼성 USB 드라이버가 없어 5초마다 재시작하던 ss_conn_daemon2, 진단용 DR-daemon 끔
      - services.jar나 cam.apk를 바꾸면 `dexrun.sh <jar>`로 다시 컴파일하고 downloads/oat.md5를 고쳐야 한다. 안 맞으면 빌드가 멈춘다
- [x] my_* 의존: DSU의 One UI는 이미 my_* 없이 부팅한다. 화면 드라이버가 찾는 display_apollo_list는 순정에도 없는 파일
- [x] test19: 손대지 않고 부팅, 충돌 0. 편안하게 화면 보기(자동·수동), 배터리 보호, 두 번 탭해 켜기가 실제 하드웨어 값을 바꾸는 것 확인. 게임·알림 소리 신호도 깨끗함(앰프 잠금). 동작하지 않던 설정을 Pad 3 하드웨어에 연결(Pad3Hw.java). 편안하게 화면 보기, 색상 필터 -> 화면 색 행렬 / 배터리 보호 -> mmi_charging_enable / 두 번 탭해 켜기 -> double_tap_enable + touchpanel.kl
- [!] test20: services.jar 관련 컴파일 코드가 쓰이지 않고 있었음(test19 로그에도 같은 문구). 원인 둘: odex가 짝이 되는 services.art를 요구하는데 삼성 원본이 남아 있었음 / services.jar의 dex 체크섬이 바뀌어 뒤의 구성 요소가 자기 odex를 거부함
- [x] test21: services.art를 함께 넣고, services.jar의 합산 CRC를 원본(864425718)과 같게 맞춤 -> 실행되는 odex 8개 -> 36개. 손대지 않고 부팅, 충돌/ANR 0
      - 터치 민감도 높이기 -> /proc/touchpanel/sensitive_level 3 (Pad3Hw가 auto_adjust_touch를 감시). 실제 손가락 느낌은 사용자 확인 필요
      - 전원 절약에서 sdhms가 죽던 문제: 삼성 발열 표가 없어서 -> j5.d4의 s0/t0/n을 비움
      - 측정: CPU 단일 17794, 8스레드 93583, GPU 약 168 frames/s, 스크롤 끊김 0%, 저장소 읽기 2324 / 쓰기 1836 MB/s
      - 설정 메뉴를 크롤러(crawl.py)로 순회. 삼성 계정이 필요한 공유 기능, 초기 설정을 마쳐야 풀리는 작업 표시줄은 고장이 아님. 이퀄라이저는 +-10 dB가 신호에 정확히 반영됨
      - spkall.sh: 여섯 스피커를 함께, 아주 작은 1 kHz로 재생하고 마이크로 측정. 왜곡 0.0%, 앰프 시작 6, 실패 0. 끝나고 다시 잠금
- [x] test22: test21 + 스피커 잠금 해제 + 부팅 효과음(powersnd) 끔. 2026-12-30 설치, 손대지 않고 부팅, 충돌/ANR 0, 실행되는 odex 36개
      - spk_free.sh: 임시로 잠근 채 신호 검사 7/7 통과 -> 이미지 자체 경로로 아주 작은 1 kHz 재생. 앰프 시작 6, 실패 0, 왜곡 0.0%
      - 사용자: 음량 1에서 음악이 깨끗함(2026-12-30). 더 큰 음량을 귀로 들은 확인은 아직 없음. 이어폰은 미시험
      - loudcheck.sh: 스피커를 임시로 잠그고 -3 dBFS 1 kHz를 음량 8/15로 재생해 신호만 검사. 왜곡 중앙값 0.002%, 최고점 0.030/0.354, 앰프 시작 0
      - pwr.sh: USB 입력 전력으로 비교(배터리 100%). CPU 한도 순정값/현재값: 정지 화면 1.79/1.80 W, 스크롤 3.02/2.98 W, 단일 작업 3.40/3.51 W. 차이가 표본 편차(0.5~1.0 W)보다 작아 CPU 한도는 바꾸지 않음. 순정 시스템 자체의 전력은 재지 못함
      - 이어폰: USB, 블루투스 경로는 스피커와 같은 출력 스트림을 쓰도록 설정돼 있음. 실제 기기로는 미시험
      - hush.sh: 새 데이터의 기본 음량이 11/15라, 부팅 직후 모든 음량을 최저로 낮춘다. test22 때는 조건 오류로 동작하지 않아 손으로 낮췄음(그동안 앰프 시작 0). 고친 뒤 새 부팅에서는 아직 미확인
- [ ] 후면은 밝은 곳에서 화질 확인 필요
- [ ] 사람이 해야 하는 확인: 터치, 진짜 펜 필기, Wi-Fi 접속, 블루투스 연결, 케이블을 뽑은 절전, 카카오톡 로그인
- 정식판에서 제거할 것: adb_keys, persist.sys.usb.config=mtp,adb, pad3dbg*(USB 루트 셸과 명령 큐 포함), pad3test.rc, 초기 설정 생략

## 6. 정식 설치
- [ ] 순정 복구 파일과 복구 방법 확인이 끝난 뒤에만 진행
- [ ] 사용자 조건: 모든 기능이 정상임을 확인한 뒤에만 순정을 덮어쓴다(2026-12-29)
- my_* 없이 부팅되는 것은 DSU에서 확인됨
- 용량: One UI 7.84 + 유지할 OnePlus 1.58 = 9.42 GiB, 한도 10.90 GiB. 순정 my_* 4.44 GiB는 함께 들어가지 않음

하지 않는 것: 삼성 부트로더, 모뎀, 커널, vendor 플래시 / 다운그레이드 / 부트로더 재잠금 / 결과물 배포

## 펜 연결 (test23, 2026-12-30)
- 사용자 보고: 펜이 옆면에 붙어 있지만 연결되지 않음 (Wi-Fi는 정상)
- 원인: 순정은 전용 앱이 펜을 페어링하고 필압 데이터와 패널 명령을 블루투스로 중계함. One UI에는 없음. `pencil_connected`만 켜는 것으로는 부족
- 확인: 부착 감지 1, 충전 전류 약 160 mA, BLE 주소 수신. 페어링은 펜이 응답하지 않아 시간 초과. 펜은 붙이거나 움직인 직후에만 신호를 냄
- `rx_soc`(순정이 펜 배터리 잔량을 쓰는 항목)로 충전을 멈춰 깨우는 방법은 효과 없음
- 수정: system_server에 `scripts/java/com/android/server/health/Pad3Pen.java` 추가. 부착 시 자동 페어링, 잠든 펜은 autoConnect로 계속 대기, 필압/명령 중계, 펜 잔량을 충전부에 전달
- 시험 도구: `scripts/pentest_run.sh`(현재 빌드에서 블루투스 부분만 시험)
- [x] test23 결과: 부착된 펜(OnePlus Stylo 2) 페어링 성공, 잔량 100%, 입력 장치 등록, 화면 껐다 켜도 연결 유지, 충돌 0
- 이 펜은 블루투스 필압 서비스가 없음(pressure false). 필압은 패널(touchpanel_pen)로 들어옴
- test23에서는 페어링 확인창을 한 번 눌러야 했음. 코드에 자동 허용과 연결 후 패널 재시작을 넣음 -> 다음 빌드(24)부터 적용, 아직 미시험
- dsu_restart.sh: 알림이 아래로 밀리면 못 찾던 문제 수정
- 새로 설치하면 One UI 데이터가 초기화되어 첫 설정과 Wi-Fi 입력을 다시 해야 함
- [ ] 진짜 필기와 필압 확인

## 빌드 26: 한국 설정(CSC)과 삼성 앱
- 원본은 한국판(KOO). CSC는 `CSC_OXM`의 `prism.img`, `optics.img`에 있음. 이 태블릿에는 해당 파티션이 없어 `/system_ext/pad3/prism`, `optics`로 넣고 early-init에서 bind. `ro.boot.carrierid=KOO`를 주면 `scs`가 `ro.csc.*`와 한국어를 설정함.
- `prism/HWRDB`(필기 인식)와 `prism/sipdb`(키보드 사전)도 함께 들어감. 인터넷 없이 한국어 필기 인식 동작.
- 삼성노트 등 기본 앱은 AP의 `userdata.img` 안 `pdp_bkup/apps_apks.zip`, `pdp_ramload.zip`에 있음. adb 설치는 `REJECTED_BY_BUILDTYPE`으로 거부되고, 실행 중인 시스템의 `/data/app`에 넣으면 지워짐. **데이터가 빈 첫 부팅**에 `/system/preload`에서 복사되게 해야 함(`scripts/kr.sh`).
- WSL은 쉬는 동안 loop 마운트를 풀어 버림. 이미지 내용은 복사본(`csc/x_prism`)으로 쓸 것.
- 순정에 덮어쓸 때: 앱까지 넣으면 약 11.8GiB라 super 한도 10.90GiB를 넘음. 앱은 다른 방법으로 넣어야 함.
- 빌드 27 예정: 쓸모없이 매초 재시도하는 `vendor.cnd`, `vendor.qesdk-securitymgr` 끄기, 지워지던 한국어 음성(TTS) 살리기.
- 빌드 27 설치(2026-12-30): 위 두 항목 적용 확인. 충돌 0건, 재시도 없음, 한국어 음성 설치됨.
- 27 첫 시도의 HASH MISMATCH는 손상이 아니라 zip에 기록되는 이미지의 읽은 시각(atime)이 하루 지나 바뀐 것. `build_ext.sh`에서 시각을 고정하고 앞부분 해시를 검사함.

## 빌드 27 사용 중 발견: 화면 키보드 안 뜸 (2026-12-30)
- 원인: 연결된 OnePlus Stylo 2가 HID 전체 키보드(22d9:386a)로도 등록되어 One UI가 외장 키보드로 보고 화면 키보드를 숨김(isAccessoryKeyboard 1).
- 수정: 글자 키를 뺀 `scripts/dbg/keylayout/Vendor_22d9_Product_386a.kl`. 실행 중인 빌드 27에는 `/data/system/devices/keylayout`에 넣어 적용, 빌드 28부터는 `build_ext.sh`가 system_ext에 넣음(아직 빌드 안 함).
- 확인: 펜 연결 상태에서 설정 검색창에 키보드 표시, `show_ime_with_hard_keyboard` 0과 1 모두 정상.

## 빌드 28~34 (2026-12-30)
- 28: 데이터 유지 업데이트 첫 시도. 리커버리로 감. 27에서 손으로 만든 /data/pad3efs의 암호화 정책이 원인으로 추정(로그로 확인하지는 못함). `encryption=None`으로 수정
- 29: 전체 설치. 펜 키보드 수정, 반복 오류(위성·이동통신 도우미·배터리 노드 등) 제거
- 30, 31: 설치하지 않음. 32: sdhms 반복 충돌로 안전장치가 재시작 → 순정. 원인은 patch_apk.py가 남긴 명령 조각. nop으로 채우도록 수정하고 vercheck.sh 추가
- 33: 전체 설치. 카메라 셔터음·녹화음 무음, sdhms 충돌 수정
- 34: 데이터 유지 업데이트 성공. 카메라 오류 로그 제거, 권한 거부 3종 해결. 전체 점검 결과는 기능점검표.md
- 남은 의문: 부팅 중 카메라 서비스가 두 번 강제 종료된 뒤 바로 살아남. 촬영에는 영향 없음, 원인 미확인

## 빌드 35 (2026-12-30, 계정 로그인 뒤 발견)
- 문제: 삼성 계정 로그인 뒤 내 디바이스 찾기(uid system)가 삼성 인증 서비스를 불러 keystore2가 두 번 abort. 앱에는 `pad3_hidden_service`로 숨겨 두었지만 system_app과 shell은 정책상 막히지 않음.
- 수정: `Pad3Hw.noAttest()`가 system_server에서 samsungattestation, securekeygeneration 이름을 가져가 "지원하지 않음" 오류로 답함. 서비스를 숨기면 앱에서 NullPointerException이 나므로 오류로 답하는 편이 안전.
- 삼성 펌웨어 업데이트 앱(`com.wssyncmldm`, `com.sec.android.soagent`)을 끔. 다른 칩셋용 펌웨어라 받으면 안 됨. 되돌리기: `pm enable <패키지>`
- 시험 결과: 34 → 35 데이터 유지 성공. keystore2 재시작 0, 앱 충돌 0, 자동 점검 46/46, 푸시 연결 정상, 업데이트 앱 2개 꺼짐 확인.
- 리마인더·비디오·스마트 스위치는 LAUNCHER 화면을 내놓지 않아 monkey로는 안 열림. `am start`로 직접 확인할 것.

## 정식 설치 (2026-12-30)
- 순정 위에 system_a, system_ext_a, product_a를 One UI로 교체. my_product_a와 my_stock_a는 빈 이미지로 교체. vendor, odm, 커널, 부트로더, 리커버리, init_boot(KernelSU 패치본)는 그대로. vbmeta 두 개는 검증 끔.
- **DSU 시험을 통과해도 정식 설치에서만 나는 문제가 3가지 있었음:**
  1. `/metadata`를 erase만 하면 안 됨. 부팅용 ramdisk에 make_f2fs가 없음 → `fastboot format:f2fs metadata`
  2. 새 데이터를 만들 때 삼성 vold가 `getRotValue`로 keystore2를 통해 없는 ISehKeyMintExtension을 기다림 → keystore2가 멈춰 로고에서 정지. `scripts/voldpatch.py`로 빈 값을 바로 돌려주게 한 `vold_pad3`를 system_ext에 넣고 `pad3vold.rc`로 교체. 빈 값은 원래 코드가 실패할 때의 반환값과 같음
  3. product의 `ro.frp.pst=/dev/block/persistent`가 이 기기에 없는 경로 → system_server 반복 충돌. 그 줄을 지워 vendor의 실제 frp 영역을 쓰게 함. 초기화 보호 기능은 살아 있음
- 부팅 성공 표시(slot-successful)를 One UI가 남기지 않아 `pad3vold.rc`가 부팅 완료 뒤 IBootControl 8번(markBootSuccessful)을 호출함
- 되돌리기: 태블릿을 fastbootd로 두고 `bash scripts/restore_stock.sh YES-ERASE` (데이터 삭제, 아직 실행해 본 적 없음)
- 이후 업데이트: `scripts/swapfinal.sh final <파티션...>` (데이터 유지). DSU용 swap.sh, auto.sh, oneui_reboot.sh는 더는 쓰지 않음
- 결과: 최종본(진단용 셸 없음)으로 부팅 2회 정상, 자동 점검 44/44, 충돌 0, 펜 연결. 초기화 직후 첫 부팅에서는 업데이트 앱 끄기가 듣지 않아 adb로 껐고, 재부팅 뒤에도 유지됨. 다시 초기화하면 `pm disable-user`를 확인할 것
- fastbootd 연결 직후 첫 전송이 USB 오류로 실패한 적이 있음(2회). 몇 초 뒤 다시 보내면 됨. `swapfinal.sh`에 재시도와 실패 시 중단을 넣음

## 최종본 (2026-12-30 밤)
- [x] 동작하지 않는 앱 정리(`rmlist.txt`). 앱을 빼면 그 앱이 선언한 방송·권한도 사라져 블루투스가 반복 충돌했음 -> `pb.sh`로 잃는 방송이 0인지 확인
- [x] 화면 모드, 화이트밸런스, 처리 속도, RAM Plus, 돌비를 Pad 3 하드웨어에 연결 (`Pad3Hw.java`, `patch_more.py`, `build_ext.sh`)
- [x] OnePlus 라이브러리만 읽는 설정값 이름 9개를 등록해 거부 로그 제거
- [x] 배포 폴더와 설치 프로그램: `mkrel.sh`, `dist/`, `mkzip.py`
- 한 번 반복: `svcjar.sh` -> `dexuser.sh <jar>` -> `round.sh dbg` (약 3분, 데이터 유지). 최종본은 `round.sh "" build` -> `mkrel.sh`

## v1.1 (2026-12-31)
- [x] 삼성 부품 검색 제거: `nolookup.py`(라이브러리 4개가 바로 "없음"을 답함), 빈 센서 허브 선언, BLE S펜 기능값 삭제, `Pad3Hw.absent/batteryRead`(배터리 노드)
- [x] 자석 커버: `CoverManagerServiceImpl`이 센서 종류 33171002(0 닫힘, 1 열림)를 듣게 함
- [x] 배터리 용량: `pwrapk.py`로 프레임워크 RRO의 전력 정보를 12140으로
- [x] `/data/app_fonts` 폴더와 레이블
- [x] 최종본을 태블릿에 데이터 유지로 설치하고 재점검, 배포 zip `_v1.1` 제작
- 배포: `mkrel.sh` -> `mkzip.py` -> split -> `zipcheck.py` -> `relup.sh v1.1 split11 relnotes11.md`(초안으로만 올림)

## 추가 점검: 순정 기능 대조 (2026-12-31 낮, 배포 zip v1.1 이후)
- [x] 144 Hz: 순정 `refresh_rate_config.xml`의 rateId 4 앱 68개가 앞에 있고 펜이 연결돼 있지 않을 때만. `Pad3Rate.java`, `DisplayModeDirector`와 `ActivityTaskManagerService`에 연결
- [x] 터치 방향: 화면 회전을 `/proc/touchpanel/oplus_tp_direction`에 씀(회전 1→1, 3→2, 나머지 0)
- [x] 펜 몸통 두 번 두드리기: 펜이 블루투스 특성 180938ac로 알림(첫 바이트 1). `Pad3Pen.clicked`가 삼성의 `SpenGestureManagerService$4`를 실행
- [x] USB 장치(OTG): 순정은 설정의 스위치가 `/sys/class/oplus_chg/usb/otg_switch`에 1을 씀. One UI에는 그 메뉴가 없어 부팅 때 자동으로 켬(`pad3.rc`). 순정과 달리 10분 뒤 자동으로 꺼지지 않음
- [x] `com.samsung.aasaservice` 충돌: `/data/system/.aasa/databases` 폴더와 레이블을 부팅 때 만듦
- 확인만 함: 스피커 좌우는 이미 회전을 따라감(HAL 로그 `updateScreenRotation`), 키보드 케이스 드라이버는 동작 중, 돌비 비전·HDR 등록됨
- 옮기지 않음: aptX HD와 LHDC(삼성 블루투스 프로그램에 없음)
- 미시험: 실제 두 번 두드리기, 실제 USB 메모리, 키보드 케이스, 이어폰, 80 W 충전, 자석 커버
- `bench.sh`는 `svc power stayon usb`를 남기므로 끝난 뒤 `svc power stayon false`

## TB371FC 글 대조 (2026-12-31 저녁)
갤러리 글(andtabcus 27213)의 수정 목록과 우리 롬을 비교. 카메라 결함 6가지, 모션 포토, GPS 요청을 고침.
- 카메라: `scripts/javacam/.../Pad3Cam.java`(값 변환), `scripts/campro.py`(연결 지점), `campatch.sh` -> `dexcam.sh` -> `round.sh dbg`
- 시험: `camcheck.sh iso|wb|hyper|pano`, `wbtest.sh`, `camtouch.sh`, `cammenu.sh`, `cammode.sh`
- 모션 포토: 삼성 앱은 `c2.sec.aac.encoder`를 이름으로 찾음. swcodec APEX의 media_codecs.xml에 별칭을 넣어 post-fs-data에서 bind
- 시험 중 한 번 system_server가 반복 재시작함(`ContextImpl`은 접근 불가 클래스). `rescue.sh`로 v1.2를 되돌림. `refcheck.sh`에 검사 추가, `round.sh`는 부팅 뒤 25초간 재시작이 없는지도 확인
- 동영상 편집기: `scripts/vechip.py`. 칩 목록에 `SM8750P`가 없어 스스로 닫히던 것을 SM8750으로 처리. `pad3.rc`에서 bind

## 갤러리의 다른 태블릿 포팅 버그 대조 (2026-12-31 밤, 배포 zip v1.4)
- [x] 밝기: `panel.py`(삼성 밝기 표를 순정 측정표로 다시 계산), `pwrapk.py`(오버레이), `Pad3Panel.smali`(`LocalDisplayAdapter` 연결). 측정은 `bri_measure.sh`
- [x] 손전등 5단계: `torchpatch.py`가 cameraserver에서 4로 제한. bind에는 `(allow init cameraserver_exec (file (mounton)))` 필요
- [x] 모니터 소리: 커널에 `/sys/class/switch` 신호가 없어 `Pad3DpAudio.smali`가 extcon을 감시
- [x] Smart View·동영상 라이브러리: `ro.soc.model` 대신 `ro.pad3.chip`(SM8750)을 읽게 하고 `wlan.wfd.hdcp=disable`
- [x] NTFS: `voldpatch.py`(삼성의 ntfs-3g 경로 사용), OnePlus의 ntfs-3g·ntfsfix·mkntfs를 system_ext에 복사
  - ntfs-3g는 디스크 이름 `public:8,1`의 쉼표에서 옵션이 잘림. `ntfs3gpatch.py`가 처리 중에만 다른 글자로 바꿈
  - 코드 21인데 연결은 남아 있으면 `setgroups` 실패. `sec_fuseblkd_untrusted`에 setgid가 필요(커널 로그에는 안 남음)
  - 시험: `ntfstest.sh`(가상 디스크, 진단 빌드 전용)

## 블루투스 이어폰 소리가 스피커로 나오던 문제 (2027-01-01, v1.4에 있음)
- 증상: 이어폰은 연결되는데 소리가 태블릿 스피커로 나옴. 로그 `APM::HwModule: createDevice: could not find HW module for device type 'AUDIO_DEVICE_OUT_BLE_HEADSET'`
- 원인: 순정 오디오 설정은 블루투스 포트에 압축 형식 목록(`encodings`)을 적음. 삼성 오디오 정책은 목록이 있는 포트면 현재 형식이 정해져 있어야 받는데, 삼성은 형식을 비워서 넘김. 삼성 자체 설정에는 방송용(LC3)에만 목록이 있음
- 수정: `amc.py`가 A2DP, LE Audio 출력과 마이크 포트에서 `encodings`를 뺌
- 시험: `btconn.sh`(가짜 이어폰을 소리 없이 등록. 0이면 받아들임, 1이면 거절). 수정 전에는 LE Audio, A2DP, 마이크 모두 1
- 두 번째 원인: 삼성 `audioserver`의 `AudioPolicyClientImpl::setDeviceConnectedState`가 아무것도 하지 않고 0만 돌려줌. 그래서 오디오 HAL이 외부 기기를 몰라 USB 헤드셋도 `createAudioPatch` -22로 무음이었음
- 수정: `asrvpatch.py`가 이 함수를 안드로이드 표준 동작으로 바꿈(`pad3/audioserver`를 `/system/bin/audioserver`에 bind, audioserver가 바뀌면 assert로 멈춤)
- 수정 뒤(설치본, 데이터 유지): LE Audio, A2DP, LE 마이크, 화면 공유 연결 0. 무음 재생(`btroute.sh`) 때 HAL이 `deep_buffer_out -> bt_ble_headset` 경로를 만들고, 해제하면 스피커로 돌아옴. 마지막 거절은 "BT device not connected"뿐(가짜 기기라 정상). 가짜 USB는 카드가 없어 1이 정상
- 실제 LE Audio 이어폰에서 잘 들림(사용자 확인, 2027-01-01 00:13). 마이크는 연결과 경로까지 확인. 남은 확인: 이어폰 마이크 녹음, A2DP 이어폰, USB 헤드셋

## 후면 사진 13MP와 건전지 오류 (2027-01-01, v1.6)
- 원인: 사진 크기는 센서 목록과 삼성 앱의 크기 표(`j9/e2`) 양쪽에 있어야 함. 센서는 4160x3120, 앱은 4128x3096이라 맞는 것이 8MP뿐이었음
- 수정: `camsize.py`가 앱 표의 4128x3096, 4128x2322, 3088x3088을 센서 크기로 바꿈. `camfeat.py`는 후면 사진 네 항목에만 적용(녹화 중 사진은 그대로)
- 앱은 고른 크기를 번호로 저장(`back_camera_resolution`). 옛 번호(0, 20, 140)가 새 표에 없으면 비율을 바꿀 때 앱이 멈춤. `Pad3Cam.migrate`가 앱 시작 때 32, 33, 79로 바꿈
- `camfeat.py`에 센서가 못 하는 녹화 크기 3개를 끄는 처리도 넣음(전에는 결과 파일을 손으로 고쳐 두어 다시 만들면 켜졌음)
- 건전지: `readNodeAsInt`의 숫자 검사가 `BatteryService`와 `MultiSbpController`에도 복사돼 있음. `patch_more.py`가 오류 기록만 제거(값은 그대로 -1)
- 시험: `ratio.sh`(비율별 촬영), `shotinfo.py`(사진을 보지 않고 크기만 확인)

## 기본 알람음이 비어 있던 문제 (2027-01-01, v1.6)
- 증상: 알람음을 고르지 않은 알람이 무음처럼 보이는데 실제로는 소리가 남(알림음 Signal, 알람 음량 11)
- 원인: 삼성은 `ro.config.alarm_alert` 등 기본 소리 이름을 vendor의 build.prop에 둠. 이 롬은 OnePlus vendor를 써서 값이 없었고, `settings system alarm_alert`가 null이었음. 시계 앱은 이때 다른 소리로 대신함
- 수정: `build_ext.sh`가 기본 소리 이름 6개를 system_ext의 build.prop에 넣음. 켜진 뒤 시스템이 알람음을 Homecoming으로 채움
- 업데이트로 설치하면 첫 부팅 때 알림음이 삼성 기본값(Spaceline)으로 한 번 바뀔 수 있음
- 시험 규칙: `SET_ALARM`은 화면만 띄워도 알람을 저장함. 시험에 쓰지 말 것. 작업을 끝낼 때 `dumpsys alarm`에 시계 알람이 남지 않았는지 확인

## 게임 무음과 이어폰 첫 소리 (2027-01-01, v1.7)
- 증상: TFT가 스피커와 이어폰 모두에서 무음. 재생은 열지만 데이터를 하나도 넣지 않음
- 원인: 삼성 `libaudiohal@aidl.so`는 HAL이 `l_uhq_buffer_scaling`에 답하지 않으면 버퍼 크기를 8로 나눔. OnePlus HAL은 이 질문을 모름. 저지연 출력이 192 대신 24, raw 출력이 144 대신 18 프레임으로 앱에 알려짐
- 수정: `halpatch.py`가 나눗셈 2곳을 없앰. 수정 뒤 TFT가 소리를 내는 것을 사용자가 확인
- 이어폰: 출력이 1초 만에 대기에 들어가고 LE Audio 이어폰은 깨어나는 데 0.7~1.1초. 삼성의 3초 보호는 A2DP에만 있음. `standbypatch.py`가 대기 시간을 3000ms로 고정
- audioserver는 AudioFlinger를 정적으로 포함함. `libaudioflinger.so`를 고쳐도 효과가 없음(한 번 헛수고함)
- `vendor.dolby.mi.metadata.log`를 등록해 돌비 재생 중 초당 약 187건의 거부 로그를 없앰
- 설치본은 v1.6 이미지에 위 변경만 더해 만들었음. `build_ext.sh`에도 같은 변경을 넣었지만 처음부터 다시 빌드해 보지는 않음
- 남은 확인: 수정 뒤 이어폰 타이핑, 영상, 연결 해제 후 스피커 복귀, 밤새 배터리

## 통화용 소리와 LE Audio 이어폰 (2027-01-02, v1.8)
- 증상: LE Audio 이어폰을 쓰는 중 디스코드 음성채팅을 나가면 해제음만 스피커로 나감
- 원인: 디스코드가 `clearCommunicationDevice()`를 먼저 부르고 해제음(USAGE_VOICE_COMMUNICATION 계열)을 냄. 정책 엔진의 STRATEGY_PHONE은 지정이 없을 때 마지막에 연결된 장치를 쓰지만 LE Audio 이어폰은 제외 목록에 있음. A2DP 이어폰은 제외되지 않음
- 수정: `enginepatch.py`가 `libaudiopolicyenginedefault.so` 제외 목록(0xcfa0)의 BLE_HEADSET을 이미 목록에 있는 HEARING_AID로 바꿈
- 확인: `build/audiotest/leroute.sh`(가상 이어폰, 무음)에서 usage 2가 스피커 -> 이어폰. `roletest.sh`에서 앱이 스피커를 고르면 스피커. 실제 디스코드 해제음은 사용자가 이어폰으로 들음
- 설치본은 v1.7 이미지에 이 변경만 더해 만들었음. `build_ext.sh`에도 넣었지만 처음부터 다시 빌드해 보지는 않음

## 엣지 패널의 앱 열기 선택 (2027-01-02, v1.9)
- 증상: 엣지 패널에서 누른 앱이 항상 전체 화면으로 열림
- 원인: 선택 대화상자(`AppsEdgeSettings`)에 팝업 행이 있지만 굿락 Home Up 값이 없으면 숨김. 저장(`split_view_by_tapping`)과 실행도 0/1만 처리
- 수정: `edgepatch.py`가 팝업 행을 보이고 2를 저장, 실행하게 함. `edgelabel.py`가 메뉴와 행 이름을 런처에 이미 있는 문자열로 바꿈. dex가 바뀌므로 `dbg/dxl.sh`로 만든 odex, vdex를 함께 덮어씌움
- 확인: `build/uitest/edgetest.sh`에서 0 = fullscreen, 1 = multi-window, 2 = freeform
- 게이밍 허브: `AddGameItemTask`가 등록할 때 시스템 게임 목록에 없으면 itemType 1로 저장. 메인 카드는 0과 12만 보여 줌. 다시 추가하면 0으로 저장됨(`build/uitest/readd.sh`, `readd2.sh`)
- 설치본은 v1.8 이미지에 이 변경만 더해 만들었음. `build_ext.sh`에도 넣었지만 처음부터 다시 빌드해 보지는 않음
