#!/bin/sh
# Mimic: Night Shift - updater helper (Linux).
# Copied next to the game by the in-game updater, then run detached.
# It waits for the game process to exit, swaps in the staged files,
# and puts the old files back if anything fails. Deleting itself last
# is safe on Linux: the script is already open by the shell.
PID="$1"
DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
STAGE="$DIR/.mns-update-staging"
BACKUP="$DIR/.mns-update-backup"
LOG="$DIR/.mns-update.log"

{
  echo "update start pid=$PID dir=$DIR"
} >> "$LOG" 2>&1

# Wait for the old game to fully exit (a running executable must not be swapped
# mid-flight). Give up after about 30 minutes rather than loop forever.
# A zombie process still answers kill -0, so treat state Z as exited too.
game_alive() {
  kill -0 "$PID" 2>/dev/null || return 1
  if [ -r "/proc/$PID/stat" ]; then
    state=$(awk '{print $3}' "/proc/$PID/stat" 2>/dev/null)
    [ "$state" = "Z" ] && return 1
  fi
  return 0
}
TRIES=0
while game_alive; do
  TRIES=$((TRIES + 1))
  if [ "$TRIES" -gt 1800 ]; then
    echo "timed out waiting for pid $PID; aborting, old version kept" >> "$LOG"
    exit 1
  fi
  sleep 1
done

mkdir -p "$BACKUP" >> "$LOG" 2>&1 || exit 1

FAIL=0
for f in "$STAGE"/*; do
  [ -f "$f" ] || continue
  b=$(basename "$f")
  if [ -e "$DIR/$b" ]; then
    mv "$DIR/$b" "$BACKUP/$b" >> "$LOG" 2>&1 || FAIL=1
  fi
  mv "$f" "$DIR/$b" >> "$LOG" 2>&1 || FAIL=1
  case "$b" in
    MimicNightShift.x86_64|play.sh) chmod +x "$DIR/$b" >> "$LOG" 2>&1 || FAIL=1 ;;
  esac
done

if [ "$FAIL" = "1" ]; then
  echo "swap failed, rolling back" >> "$LOG"
  for f in "$BACKUP"/*; do
    [ -f "$f" ] || continue
    b=$(basename "$f")
    mv -f "$BACKUP/$b" "$DIR/$b" >> "$LOG" 2>&1 || true
  done
  echo "rollback done, old version restored" >> "$LOG"
  exit 1
fi

rm -rf "$STAGE" "$BACKUP"
echo "update ok" >> "$LOG"
rm -f "$0"
exit 0
