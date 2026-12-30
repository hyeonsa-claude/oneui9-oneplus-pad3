# One UI 9 for OnePlus Pad 3 (OPD2415) - installer. ERASES the tablet.
param([switch]$Yes, [string]$Tools = '', [switch]$Restore, [string]$Stock = '', [switch]$NoReboot)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$img = Join-Path $here 'images'
if (-not $Stock) { $Stock = Join-Path $here 'stock' }
$NEED = @(Get-Content (Join-Path $here 'supported.txt') | Where-Object { $_ -and $_ -notmatch '^#' })
function Say($k, $e) { Write-Host "$k"; if ($e) { Write-Host "  $e" -ForegroundColor DarkGray } }
function Stop-Here($k, $e) { Write-Host ''; Write-Host "중단 / STOPPED: $k" -ForegroundColor Red; Write-Host "  $e" -ForegroundColor Red; exit 1 }

# --- tools: Google's own download, not part of this package
if (-not $Tools) { $Tools = Join-Path $here 'platform-tools' }
if (-not (Test-Path (Join-Path $Tools 'fastboot.exe'))) {
  Say 'Google 공식 도구(platform-tools)를 내려받습니다.' 'Downloading platform-tools from Google.'
  [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $ProgressPreference = 'SilentlyContinue'
  $z = Join-Path $here 'platform-tools.zip'
  Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $z -UseBasicParsing
  Expand-Archive $z $here -Force; Remove-Item $z
  $Tools = Join-Path $here 'platform-tools'
}
$F = Join-Path $Tools 'fastboot.exe'; $A = Join-Path $Tools 'adb.exe'
foreach ($t in $F, $A) { $s = Get-AuthenticodeSignature $t; if ($s.Status -ne 'Valid' -or $s.SignerCertificate.Subject -notmatch 'Google LLC') { Stop-Here "$t 의 서명이 Google 것이 아닙니다." 'Tool signature is not from Google.' } }

# native tools write to stderr even when all is well, so run them through cmd and look at the exit code
function Run([string]$exe, [string]$a) { $o = cmd /c "`"`"$exe`" $a 2>&1`""; $script:rc = $LASTEXITCODE; return ,@($o) }
function Get-FbVar($n) { $l = (Run $F "getvar $n") | Where-Object { $_ -match "^$([regex]::Escape($n)):\s*(.*)$" } | Select-Object -First 1; if ($l) { return ($l -replace "^$([regex]::Escape($n)):\s*", '').Trim() } return '' }
function Usb { @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object { $_.InstanceId -match '^USB\\VID_18D1&PID_(4EE0|D00D)' }) }
function Fb { @(Run $F 'devices' | Where-Object { $_ -match '\s+fastboot' }) }

# --- 1. files
Say '[1/4] 파일을 검사합니다. 1분쯤 걸립니다.' 'Checking files.'
if ($Restore) {
  # the boot images' own signatures are checked by nothing here, so at least refuse missing or cut-off files
  $min = @{ system = 500MB; system_ext = 500MB; product = 100MB; my_product = 1GB; my_stock = 1GB; vbmeta = 4KB; vbmeta_system = 4KB }
  foreach ($p in $min.Keys) { $q = Join-Path $Stock "$p.img"; if (-not (Test-Path $q) -or (Get-Item $q).Length -lt $min[$p]) { Stop-Here "순정 파일이 없거나 너무 작습니다: $q" 'Stock image missing or too small.' } }
} else {
  foreach ($l in Get-Content (Join-Path $here 'SHA256SUMS.txt')) {
    if ($l -notmatch '^([0-9a-f]{64})\s+\*?(.+)$') { continue }
    $h = $Matches[1]; $n = $Matches[2]; $p = Join-Path $here $n
    if (-not (Test-Path $p) -or (Get-FileHash $p -Algorithm SHA256).Hash -ne $h) { Stop-Here "파일이 없거나 손상되었습니다: $n" 'File missing or damaged. Extract the zip again.' }
  }
}

# --- 2. reach the install mode (fastbootd)
Say '[2/4] 태블릿을 찾습니다.' 'Looking for the tablet.'
$end = (Get-Date).AddMinutes(5); $asked = $false; $drv = $false; $wait = Get-Date
while ($true) {
  $fb = Fb
  if ($fb.Count -gt 1) { Stop-Here '기기가 둘 이상 연결되어 있습니다. 하나만 남기세요.' 'More than one device.' }
  if ($fb.Count -eq 1) { if ((Get-FbVar 'is-userspace') -eq 'yes') { break }; Run $F 'reboot fastboot' | Out-Null; Start-Sleep 8; continue }
  $ad = @(Run $A 'devices' | Where-Object { $_ -match '\tdevice$' })
  if ($ad.Count -gt 1) { Stop-Here '기기가 둘 이상 연결되어 있습니다. 하나만 남기세요.' 'More than one device.' }
  if ($ad.Count -eq 1) { Run $A 'reboot fastboot' | Out-Null; $wait = (Get-Date).AddSeconds(45); Start-Sleep 12; continue }
  if (-not $drv -and @(Usb | Where-Object { $_.Status -ne 'OK' }).Count) {
    $drv = $true; Say 'USB 드라이버가 없어 Google 드라이버를 설치합니다. 관리자 확인 창에서 "예"를 누르세요.' 'Installing the Google USB driver (administrator prompt).'
    $d = Join-Path $here 'usb_driver'
    if (-not (Test-Path "$d\android_winusb.inf")) { $z = Join-Path $here 'usb_driver.zip'; Invoke-WebRequest 'https://dl.google.com/android/repository/latest_usb_driver_windows.zip' -OutFile $z -UseBasicParsing; Expand-Archive $z $here -Force; Remove-Item $z }
    Start-Process pnputil.exe -ArgumentList "/add-driver `"$d\android_winusb.inf`" /install" -Verb RunAs -Wait; Start-Sleep 5; continue
  }
  if (-not $asked -and (Get-Date) -gt $wait) { $asked = $true; Say '태블릿을 켜고 USB 디버깅을 허용하거나, 리커버리에서 fastboot를 선택하세요.' 'Turn on USB debugging and allow this PC, or choose fastboot in recovery.' }
  if ((Get-Date) -gt $end) { Stop-Here '태블릿을 찾지 못했습니다. README의 "연결이 안 될 때"를 보세요.' 'Tablet not found.' }
  Start-Sleep 2
}
Start-Sleep 4

# --- 3. is this really the right tablet? nothing has been changed so far
Say '[3/4] 기종과 펌웨어를 확인합니다.' 'Checking model and firmware.'
$vf = Get-FbVar 'vendor-fingerprint'; $slot = Get-FbVar 'current-slot'
if ((Get-FbVar 'unlocked') -ne 'yes') { Stop-Here '부트로더가 잠겨 있습니다. 먼저 잠금을 해제하세요.' 'Boot loader is locked.' }
# the fingerprint name is shared by several OnePlus models, so the exact sizes of the two driver partitions must match as well
$id = "$vf|$(Get-FbVar "partition-size:vendor_$slot")|$(Get-FbVar "partition-size:odm_$slot")"
if ($NEED -notcontains $id) { Stop-Here "지원하지 않는 기종이거나 펌웨어 버전이 다릅니다: $id" "Supported: $($NEED -join ', '). Nothing was changed." }
if ($slot -ne 'a' -and $slot -ne 'b') { Stop-Here "슬롯을 읽지 못했습니다: '$slot'" 'Cannot read the slot.' }
$snap = Get-FbVar 'snapshot-update-status'
if ($snap -and $snap -ne 'none') { Stop-Here "끝나지 않은 시스템 업데이트가 있습니다($snap). 순정을 한 번 켜서 마친 뒤 다시 하세요." 'An update is still being merged.' }
Write-Host "  OK: $vf / slot $slot"
if (-not $Yes) {
  Write-Host ''; Write-Host '태블릿의 모든 데이터가 지워집니다. 계속하려면 ERASE 를 입력하세요.' -ForegroundColor Yellow
  if ((Read-Host 'Everything on the tablet will be erased. Type ERASE') -cne 'ERASE') { Stop-Here '취소했습니다. 바뀐 것은 없습니다.' 'Cancelled. Nothing was changed.' }
}

# --- 4. install
Say '[4/4] 설치합니다. 6분쯤 걸립니다. 케이블을 뽑지 마세요.' 'Installing, about 6 minutes. Do not unplug.'
function Must([string]$a) {
  for ($t = 1; $t -le 3; $t++) { $o = Run $F $a; if ($rc -eq 0) { Write-Host "  $(Get-Date -f HH:mm:ss) OK  $($a -replace [regex]::Escape($here), '')"; return }; Start-Sleep 5 }
  $o | Select-Object -Last 4 | Write-Host
  Stop-Here "실패: $a" 'The tablet is still in install mode: do not switch it off. Run install.bat again, or restore stock (README).'
}
Run $F 'gsi wipe' | Out-Null
foreach ($p in 'bigball','carrier','engineering','heytap','manifest','product','region','stock','preload','company') { Run $F "delete-logical-partition my_${p}_$slot-cow" | Out-Null }
foreach ($p in 'system','system_ext','product','vendor','odm','vendor_dlkm','system_dlkm') { Run $F "delete-logical-partition ${p}_$slot-cow" | Out-Null }
foreach ($p in 'my_product','my_stock','system','system_ext','product') { Must "resize-logical-partition ${p}_$slot 4096" }
if ($Restore) {
  foreach ($p in 'system','system_ext','product','my_product','my_stock','vbmeta','vbmeta_system') { Must "flash ${p}_$slot `"$Stock\$p.img`"" }
} else {
  foreach ($p in 'my_product','my_stock') { Must "flash ${p}_$slot `"$img\empty.img`"" }
  foreach ($p in 'product','system_ext','system') { Must "flash ${p}_$slot `"$img\$p.img`"" }
  Must "--disable-verity --disable-verification flash vbmeta_$slot `"$img\vbmeta.img`""
  Must "--disable-verity --disable-verification flash vbmeta_system_$slot `"$img\vbmeta_system.img`""
}
Must 'format:f2fs metadata'
Must 'erase userdata'
if ($NoReboot) { Say '기록을 마쳤습니다. 다시 시작하지 않았습니다.' 'Written, not restarted.'; exit 0 }
Must 'reboot'
Write-Host ''; Say '설치가 끝났습니다. 첫 부팅은 1~3분 걸립니다.' 'Done. The first start takes 1-3 minutes.'
