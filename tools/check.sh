#!/bin/bash
# Analyze and test everything; prints one summary line. Full output of a
# failing step goes to stderr so it can be read when needed. The five steps
# run at the same time, each with its own log.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
names=(analyze app-tests metrics-tests store-tests strap-tests importers-tests)
logs=()
pids=()
step() { # name, dir, command...
  local name=$1 dir=$2; shift 2
  local log
  log="$(mktemp)"
  logs+=("$log")
  (cd "$root/$dir" && "$@") >"$log" 2>&1 &
  pids+=($!)
}
# screens_test.dart holds two ~50 s tests that cannot overlap inside one
# process, so the app tests run as three processes: that file's light-mode
# tests, the rest of that file, and every other file. Together they cover
# every test.
# All three share app/build as they start (unit_test_assets, native_assets),
# and one can crash on another's half-made files before any test runs. A process
# that printed no test line is tried again; a test that fails is never retried.
# A passing process prints its last line, a failing one all of it, so the
# failure is what check.sh shows.
app_test_run() {
  local log code try
  log="$(mktemp)"
  for try in 1 2 3; do
    flutter test "$@" >"$log" 2>&1
    code=$?
    [ $code -ne 0 ] && ! grep -qE '^[0-9]+:[0-9]+ \+[0-9]+' "$log" || break
    sleep $try
  done
  if [ $code -eq 0 ]; then tail -1 "$log"; else cat "$log"; fi
  rm -f "$log"
  return $code
}
app_tests() {
  local pids=() ok=0
  app_test_run test/screens_test.dart --name 'light\)$' & pids+=($!)
  app_test_run test/screens_test.dart --name '^(?!.*light\)$)' & pids+=($!)
  app_test_run $(ls test/*_test.dart | grep -v '/screens_test.dart$') & pids+=($!)
  for pid in "${pids[@]}"; do wait "$pid" || ok=1; done
  return $ok
}
step analyze app flutter analyze
step app-tests app app_tests
step metrics-tests packages/metrics dart test
step store-tests packages/store dart test
step strap-tests packages/strap sh -c 'dart analyze --fatal-infos && dart test'
step importers-tests packages/importers dart test
fail=()
for i in "${!names[@]}"; do
  if ! wait "${pids[$i]}"; then
    fail+=("${names[$i]}")
    echo "── ${names[$i]} failed ──" >&2
    tail -40 "${logs[$i]}" >&2
  fi
done
rm -f "${logs[@]}"
if [ ${#fail[@]} -eq 0 ]; then echo "check: OK (analyze, app, metrics, store, strap, importers)"; else echo "check: FAILED: ${fail[*]}"; exit 1; fi
