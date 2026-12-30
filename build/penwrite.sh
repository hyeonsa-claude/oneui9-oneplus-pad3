export MSYS_NO_PATHCONV=1; A=./tools/platform-tools-dl/platform-tools/adb.exe
python -I scripts/penwrite.py $@; $A push downloads/pen.bin downloads/pen.idx /data/local/tmp/ | tail -1; bash scripts/q.sh 25 < scripts/peninj.sh; $A shell 'rm -f /data/local/tmp/pen.bin /data/local/tmp/pen.idx; sleep 1'
