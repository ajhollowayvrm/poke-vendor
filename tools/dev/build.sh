#!/bin/zsh
# Build Debug for the sim. Prints errors and the warning count.
SIM=71A78071-D59E-49CF-A140-8E99A26A87C6
cd /Users/ajholloway/personal/PokeVendor/app
[ "$1" = "gen" ] && xcodegen generate >/dev/null
xcodebuild -project PokeVendor.xcodeproj -scheme PokeVendor -configuration Debug -destination "id=$SIM" -derivedDataPath build build > /tmp/pokevendor-build.log 2>&1
rc=$?
grep -E "error:" /tmp/pokevendor-build.log | sort -u | head -40
echo "warnings: $(grep -E 'warning:' /tmp/pokevendor-build.log | grep -v 'appintents\|xcodebuild' | sort -u | wc -l)"
grep -E "warning:" /tmp/pokevendor-build.log | grep -v 'appintents\|xcodebuild' | sort -u | head -10
echo "rc=$rc $(tail -1 /tmp/pokevendor-build.log)"
