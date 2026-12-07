#!/bin/bash
# Phase 13 pass gate for UI-test run evidence (13-VALIDATION.md, D-04, D-07, D-17).
#
# Reads the xcresult summary JSON files that the executor saves with
#   xcrun xcresulttool get test-results summary --path <bundle> > build/p13/summaries/<name>.json
# and exits non-zero unless the counted runs are green. Fields read (xcresulttool 25407 format,
# checked against build/p11-full.xcresult on 2026-12-07): top-level "result" ("Passed"),
# "failedTests", "passedTests", "skippedTests", "testFailures[].testIdentifierString", and
# "devicesAndConfigurations[0].device.deviceName".
#
# MCP gap (AGENTS.md "Xcode MCP first"): no Xcode MCP tool reads an .xcresult bundle, so the
# summaries come from xcresulttool; plutil here only parses those saved files. Full list of the
# named gaps: plan 13-01 context item 7. Only counted "-r<k>.json" files belong in the top folder;
# other evidence goes in evidence/ (plan 13-01 context item 8).
#
# Usage:
#   13-runs-gate.sh [options] <N|latest> <name-glob>
#
#   <N>       Every group must hold exactly N summary files, and every one of them must pass.
#             Use 3 for a deterministic fix, 5 for a timing fix or a D1 method (D-07, D-17).
#   latest    Only the newest file of each group must pass (regression and smoke class runs).
#   <glob>    find -name pattern, matched in build/p13/summaries only (not in subfolders).
#             Files are grouped by name with the trailing "-r<k>.json" removed, so one glob can
#             cover several test ids ("13-13-*.test_*-r*.json": exactly N runs per test id).
#
# Options:
#   --class         Allow skipped tests (a class run may contain the documented conditional skips).
#                   Without it, a summary with any skipped test fails (a skipped test is not a pass).
#   --allow-empty   Zero matching files is a pass (only where the plan says the branch may not happen).
#   --allow-known <ledger>
#                   In "latest" mode, a failing newest file still passes when every failing test id
#                   appears in <ledger> on a line that also contains "same failure post-helper".
#
# A pass needs: result == Passed (or, with --allow-known, only known failures), failedTests == 0,
# passedTests >= 1, skippedTests == 0 unless --class, deviceName == "iPhone 18 Pro".
#
# Series rule: when a post-fix series fails and a further fix is made, move that series into
# build/p13/summaries/superseded/ (record it in 13-TRIAGE.md) and start again at -r1. The gate
# never reads the superseded folder, so the counted series is always one unbroken N of N.

set -u
dir="${P13_SUMMARIES:-build/p13/summaries}"
allow_skips=0
allow_empty=0
known_ledger=""

while [ $# -gt 0 ]; do
  case "$1" in
    --class) allow_skips=1; shift ;;
    --allow-empty) allow_empty=1; shift ;;
    --allow-known) known_ledger="${2:-}"; shift 2 ;;
    *) break ;;
  esac
done

if [ $# -ne 2 ]; then
  echo "usage: 13-runs-gate.sh [--class] [--allow-empty] [--allow-known <ledger>] <N|latest> <name-glob>" >&2
  exit 2
fi
want="$1"
glob="$2"

field() { plutil -extract "$1" raw -o - "$2" 2>/dev/null; }

# check_one <file> <mode: strict|known> -> 0 when the run counts as green
check_one() {
  local f="$1" mode="$2" result failed passed skipped device ids id
  result=$(field result "$f")
  failed=$(field failedTests "$f")
  passed=$(field passedTests "$f")
  skipped=$(field skippedTests "$f")
  device=$(field devicesAndConfigurations.0.device.deviceName "$f")
  if [ "$device" != "iPhone 18 Pro" ]; then
    echo "FAIL $f: deviceName '$device' is not iPhone 18 Pro"; return 1
  fi
  if [ "${passed:-0}" -lt 1 ] 2>/dev/null || [ -z "$passed" ]; then
    echo "FAIL $f: passedTests '${passed:-missing}' (no test passed)"; return 1
  fi
  if [ "$allow_skips" -eq 0 ] && [ "${skipped:-0}" != "0" ]; then
    echo "FAIL $f: skippedTests $skipped (a skipped test is not a pass)"; return 1
  fi
  if [ "$result" = "Passed" ] && [ "${failed:-1}" = "0" ]; then
    return 0
  fi
  if [ "$mode" = "known" ] && [ -n "$known_ledger" ]; then
    ids=$(plutil -extract testFailures json -o - "$f" 2>/dev/null \
      | tr ',' '\n' | sed -n 's/.*"testIdentifierString":"\(.*\)".*/\1/p' | sed 's#\\/#/#g' | sort -u)
    if [ -z "$ids" ]; then
      echo "FAIL $f: result '$result', failedTests '$failed', no failure ids to match"; return 1
    fi
    while IFS= read -r id; do
      if ! grep -F -- "$id" "$known_ledger" | grep -q "same failure post-helper"; then
        echo "FAIL $f: $id failed and is not a ledger row marked 'same failure post-helper'"; return 1
      fi
    done <<< "$ids"
    echo "KNOWN $f: only baseline rows marked 'same failure post-helper' failed"
    return 0
  fi
  echo "FAIL $f: result '$result', failedTests '$failed'"
  return 1
}

files=$(find "$dir" -maxdepth 1 -type f -name "$glob" 2>/dev/null | sort -V)
if [ -z "$files" ]; then
  if [ "$allow_empty" -eq 1 ]; then echo "PASS (no runs matched '$glob'; --allow-empty)"; exit 0; fi
  echo "FAIL: no summary matches '$glob' in $dir"; exit 1
fi

groups=$(printf '%s\n' "$files" | sed -E 's/-r[0-9]+\.json$//' | sort -u)
status=0
while IFS= read -r g; do
  members=$(printf '%s\n' "$files" | awk -v g="$g" '{ s = $0; sub(/-r[0-9]+\.json$/, "", s); if (s == g && s != $0) print $0 }')
  if [ -z "$members" ]; then
    echo "FAIL $g: file names must end in -r<k>.json"; status=1; continue
  fi
  count=$(printf '%s\n' "$members" | grep -c .)
  if [ "$want" = "latest" ]; then
    newest=$(printf '%s\n' "$members" | sort -V | tail -n 1)
    mode=strict; [ -n "$known_ledger" ] && mode=known
    check_one "$newest" "$mode" || status=1
  else
    if [ "$count" -ne "$want" ]; then
      echo "FAIL $g: $count runs, exactly $want required"; status=1; continue
    fi
    while IFS= read -r f; do check_one "$f" strict || status=1; done <<< "$members"
  fi
done <<< "$groups"

if [ "$status" -eq 0 ]; then echo "PASS $want '$glob'"; fi
exit "$status"
