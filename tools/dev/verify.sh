#!/bin/zsh
# Verify mode: builds the app, runs it in the simulator with -verify, prints the results file.
# Usage: tools/dev/verify.sh [--no-build] [--only <check>]
# Exit: 0 all checks pass. 1 a check failed. 2 no complete results file. 3 the build failed.
SIM=${SIM:-71A78071-D59E-49CF-A140-8E99A26A87C6}
ID=com.ajholloway.pokevendor
ROOT=${0:A:h:h:h}
APP=$ROOT/app/build/Build/Products/Debug-iphonesimulator/PokeVendor.app
TIMEOUT=${TIMEOUT:-900}
build=1
only=()
while (( $# )); do
  case $1 in
    --no-build) build=0 ;;
    --only) only=(-only $2); shift ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
  shift
done

started=$(date +%s)
if (( build )) || [[ ! -d $APP ]]; then
  out=$($ROOT/tools/dev/build.sh)
  print -r -- "$out"
  [[ $out == *"rc=0 "* ]] || { echo "VERIFY: the build failed"; exit 3; }
fi

# The perk IDs that have a hook in the game code. A running app cannot see its call sites.
hooks=$(grep -rhoE '(perkActive\(\.|person\.perk\.id == \.)[A-Za-z]+' $ROOT/app/PokeVendor --include='*.swift' \
  --exclude-dir=Verify --exclude=InfluencerCatalog.swift | sed -E 's/.*\.//' | sort -u | paste -sd, -)

xcrun simctl boot $SIM 2>/dev/null
xcrun simctl bootstatus $SIM >/dev/null
xcrun simctl terminate $SIM $ID 2>/dev/null
# Build rule: always delete the app before an install. Its save goes with it.
xcrun simctl uninstall $SIM $ID 2>/dev/null
xcrun simctl install $SIM $APP || { echo "VERIFY: the install failed"; exit 2; }
data=$(xcrun simctl get_app_container $SIM $ID data) || exit 2
results=$data/Documents/verify-results.txt
rm -f $results $data/Documents/verify-progress.txt

run=$$-$started
# simctl puts the --stderr path inside the data folder of the simulator.
errors=$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/tmp/pokevendor-verify.err
args=(-verify $run -verifyhooks $hooks "${only[@]}")
extra=()
restarts=0
while true; do
  rm -f $errors
  launched=$(xcrun simctl launch --stderr=/tmp/pokevendor-verify.err $SIM $ID "${args[@]}" "${extra[@]}") || { echo "VERIFY: the launch failed"; exit 2; }
  pid=${launched##*: }
  (( restarts )) || echo "results file: $results"
  waited=0
  while ! { [[ -f $results ]] && grep -qx END $results && [[ $(head -1 $results) == "VERIFY run=$run" ]]; } \
      && (( waited < TIMEOUT )) && kill -0 $pid 2>/dev/null; do
    sleep 1
    (( waited++ ))
  done
  # The app can end right after the last write, so look one more time.
  sleep 1
  xcrun simctl terminate $SIM $ID 2>/dev/null
  [[ -f $results ]] && grep -qx END $results && break
  # A crash in a check: start again, and the app marks that check as FAIL.
  [[ -f $results ]] && tail -1 $results | grep -q '^BEGIN ' && (( waited < TIMEOUT && restarts < 20 )) || break
  # The lines of the crash report that name the fault and the game functions.
  crash=$(grep -m1 -E 'Fatal|fatal' $errors | tr -d '\r')
  frames=$(grep -oE 'GameStore\.[A-Za-z0-9_]+\(' $errors | grep -v -E '\.(data|influencerState|save)' | awk '!seen[$0]++' | head -3 | sed 's/($//' | paste -sd' ' -)
  (( restarts++ ))
  extra=(-verifyresume -verifycrash "${crash:-no fatal message} ${frames}")
done

if [[ ! -f $results ]]; then
  echo "VERIFY FAIL: no results file after ${waited}s. The app crashed, stopped, or passed the limit of ${TIMEOUT}s."
  exit 2
fi
cat $results
if [[ $(head -1 $results) != "VERIFY run=$run" || $(tail -1 $results) != "END" ]]; then
  echo "VERIFY FAIL: the results file is not complete or is from another run"
  exit 2
fi
echo "wall clock: $(( $(date +%s) - started ))s (build $( (( build )) && echo included || echo excluded ))"
grep -qE '^[0-9]+ checks: [0-9]+ passed, 0 failed, ' $results && ! grep -q '^FAIL ' $results || exit 1
