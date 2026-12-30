# rsh.sh [seconds] < script : run stdin as root in the test image over USB serial
cat > downloads/rsh_in.sh; powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/rsh.ps1 -File "$(cygpath -w "$PWD/downloads/rsh_in.sh")" -Sec ${1:-20} | tr -d '\r'
