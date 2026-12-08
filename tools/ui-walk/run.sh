#!/bin/zsh
# Runs the UI walker on the simulator, exports every screenshot, and writes the coverage report.
# Usage: tools/ui-walk/run.sh [-o id-prefix,id-prefix] [-t testName]
#   -o  walk only the checklist entries whose ID starts with a prefix
#   -t  run one test method: testRoutes, testSheets, testCovers, testDialogs, testOverlays, testLargeText
# Do not run this while the `-test` game tests run: both use the same simulator.
set -u
SIM=71A78071-D59E-49CF-A140-8E99A26A87C6
HERE=${0:A:h}
APP=${HERE:h:h}/app
STAMP=$(date +%Y-%m-%d_%H%M%S)
OUT=$HERE/out/$STAMP
ONLY=""
TEST=""
while getopts "o:t:" opt; do
  case $opt in
    o) ONLY=$OPTARG ;;
    t) TEST=$OPTARG ;;
  esac
done
mkdir -p "$OUT"
python3 "$HERE/build_checklist.py" >/dev/null
cd "$APP" && xcodegen generate >/dev/null
ARGS=()
[ -n "$TEST" ] && ARGS+=(-only-testing:PokeVendorUITests/WalkerTests/$TEST)
xcrun simctl boot $SIM 2>/dev/null
TEST_RUNNER_UIWALK_ONLY=$ONLY xcodebuild test -project PokeVendor.xcodeproj -scheme PokeVendor -configuration Debug \
  -destination "id=$SIM" -derivedDataPath build -resultBundlePath "$OUT/walk.xcresult" \
  -parallel-testing-enabled NO "${ARGS[@]}" > "$OUT/xcodebuild.log" 2>&1
echo "xcodebuild finished: $(tail -3 "$OUT/xcodebuild.log" | tr '\n' ' ')"
xcrun xcresulttool export attachments --path "$OUT/walk.xcresult" --output-path "$OUT/raw" > "$OUT/export.log" 2>&1
python3 "$HERE/report.py" "$OUT" "$ONLY"
echo "Screens: $OUT/screens"
echo "Report: $OUT/coverage.md"
