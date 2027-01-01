@echo off
cd /d "%~dp0"
set N=OneUI9_OnePlusPad3_OPD2415_17.0.0.103_v1.7.zip
echo Joining the parts. This takes a few minutes.
copy /b %N%.001+%N%.002+%N%.003+%N%.004+%N%.005 %N%
if errorlevel 1 (echo FAILED: a part is missing or the disk is full. & pause & exit /b 1)
powershell -NoProfile -Command "$w=((Get-Content SHA256SUMS.txt | Where-Object {$_ -match '\.zip$'}) -split ' ')[0]; if ((Get-FileHash $env:N -Algorithm SHA256).Hash -eq $w) {'OK: the file is complete. Extract it and read README.md.'} else {'BAD: download the parts again.'; exit 1}"
pause
