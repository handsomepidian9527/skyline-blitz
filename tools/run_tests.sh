#!/bin/zsh
# Runs every automated test suite headless and prints a summary.
# usage: tools/run_tests.sh            (all phases)
#        tools/run_tests.sh 2 5        (only phases 2 and 5)
cd "$(dirname "$0")/.."
if (( $# )); then phases=("$@"); else phases=(1 2 3 4 5 6 7 8 9 10 11 12 13 14); fi
fail=0
for n in $phases; do
  mkdir -p .scratch; log=".scratch/test_phase$n.log"
  extra=()
  [[ $n -ge 4 ]] && extra=(--fixed-fps 60)
  godot --headless --path . $extra res://tests/test_phase$n.tscn > "$log" 2>&1 &
  pid=$!
  ( for i in {1..420}; do sleep 1; kill -0 $pid 2>/dev/null || exit; grep -q "Parse Error\|Failed to load script" "$log" && break; done; kill $pid 2>/dev/null ) > /dev/null 2>&1 &
  watchdog=$!
  wait $pid; code=$?
  kill $watchdog 2>/dev/null
  checks=$(grep -c "^  ok" "$log")
  result=$(grep -E "^(PASS|FAIL):" "$log" | tail -1)
  printf "phase %s: %-22s (%s ok checks)\n" "$n" "${result:-NO RESULT (exit $code)}" "$checks"
  grep "^  FAIL" "$log"
  [[ $code -ne 0 ]] && fail=1
done
exit $fail
