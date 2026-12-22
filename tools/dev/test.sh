#!/bin/zsh
# Install and run -test. Prints the result file.
SIM=71A78071-D59E-49CF-A140-8E99A26A87C6
APPDIR=/Users/ajholloway/personal/PokeVendor/app/build/Build/Products/Debug-iphonesimulator/PokeVendor.app
xcrun simctl boot $SIM 2>/dev/null
pkill -f "simctl launch --console-pty" 2>/dev/null
xcrun simctl terminate $SIM com.ajholloway.pokevendor 2>/dev/null
xcrun simctl install $SIM $APPDIR || exit 1
DATA=$(xcrun simctl get_app_container $SIM com.ajholloway.pokevendor data)
rm -f "$DATA/Documents/test-result.txt"
xcrun simctl launch $SIM com.ajholloway.pokevendor -test >/dev/null
for i in $(seq 1 90); do
  sleep 2
  [ -f "$DATA/Documents/test-result.txt" ] && grep -q "TEST OK\|TEST FAILED" "$DATA/Documents/test-result.txt" && break
  pgrep -f "$SIM.*PokeVendor.app/PokeVendor" >/dev/null || { echo "APP EXITED (crash?)"; break; }
done
grep -E "TEST OK|TEST FAILED|FAIL" "$DATA/Documents/test-result.txt" 2>/dev/null | head -30 || echo "NO RESULT FILE"
grep -q "TEST OK" "$DATA/Documents/test-result.txt" 2>/dev/null
