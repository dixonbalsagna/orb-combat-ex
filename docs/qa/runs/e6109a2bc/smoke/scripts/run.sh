# usage: run.sh <log name> <case> <data folder name> <limit s>
S="${SMOKE_DIR:?set SMOKE_DIR to a scratch folder holding pkg/, probe/, logs/}"
G="$S/pkg/orb-combat-ex-ORB-PRIVATE-windows-x86_64"
REPO="${REPO:?set REPO to the repository}"
export ORB_RUN_DATA="$S/data/$3"
# below-normal priority for this run's own program only (matched by its scratch path)
( for i in $(seq 1 40); do sleep 0.5; powershell -NoProfile -NonInteractive -Command "\$p = Get-Process orb-combat-ex -ErrorAction SilentlyContinue | Where-Object { \$_.Path -like '*smoke-e6109a2b*' }; if (\$p) { \$p | ForEach-Object { \$_.PriorityClass = 'BelowNormal' }; exit 0 } else { exit 1 }" && break; done ) > /dev/null 2>&1 &
start=$(date +%s)
timeout "$4" bash "$REPO/tools/godot-run.sh" --program "$G/orb-combat-ex.exe" --max-fps 60 -- --q-case="$2" --q-token=smoke-e6109a2b --q-keys="$S/probe/keys.json" > "$S/logs/$1.log" 2>&1
echo "run $1 exit=$? wall=$(( $(date +%s) - start ))s at $(date +%H:%M)" | tee -a "$S/logs/runs.txt"
