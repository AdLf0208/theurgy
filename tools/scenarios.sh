#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Runs the in-game scenario suites (scenarios/*.mjs) one after another, each in its own
# game home under .local/, and prints one PASS/FAIL line per suite.
#
#   THEURGY_GAME_VERSION  the launcher version folder built with this mod
#                         (<launcher data>/versions/native-<build>-<hash>)
#   THEURGY_LAUNCHER      horizon-launcher, whose Play starts the game
#   HORIZON_LAUNCHER_HOME that launcher's data folder, when it is not the default
#
#   tools/scenarios.sh                 every suite
#   tools/scenarios.sh headless        the suites that need no window
#   tools/scenarios.sh gui             the suites that read pixels or send window input
#   tools/scenarios.sh book render     the suites named
set -u
cd "$(dirname "$0")/.."
HEADLESS="all interactions fluids vat-interactions reformation flux incubation-chaos items tools
divination logistics logistics-advanced wire-graph filters filter-matching standard-attributes
special-attributes attribute-filters content-rules worldgen config-attunement persistence
review-fixes"
GUI="render wire-render sal-fluid book filter-ui wand tooltips client client-features item-icons"
BUILTIN=" all interactions items flux logistics tools divination wand filters content-rules incubation-chaos persistence reformation fluids "
case "${1:-}" in
  "") suites="$HEADLESS $GUI" ;;
  headless) suites="$HEADLESS" ;;
  gui) suites="$GUI" ;;
  *) suites="$*" ;;
esac
mkdir -p runs
pass=0; fail=0
for suite in $suites; do
  case "$BUILTIN" in *" $suite "*) mode="$suite" ;; *) mode="custom:$suite" ;; esac
  gui=0; case " $(echo $GUI) " in *" $suite "*) gui=1 ;; esac
  log="runs/$suite.log"
  if THEURGY_GUI=$gui node tools/game.mjs "$mode" >"$log" 2>&1; then
    pass=$((pass+1)); echo "PASS $suite: $(grep -E '_PASS' "$log" | tail -1)"
  else
    fail=$((fail+1)); echo "FAIL $suite: $(grep -E 'Error|FAILED|halted' "$log" | head -1 | cut -c1-300)"
  fi
done
echo "suites: $pass passed, $fail failed"
[ "$fail" = 0 ]
