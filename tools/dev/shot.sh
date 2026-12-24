#!/bin/zsh
# shot.sh <name> <launch args...>: install, launch with args, wait, screenshot to scratchpad/shots/<name>.png
SIM=71A78071-D59E-49CF-A140-8E99A26A87C6
OUT=/tmp/pokevendor-shots; mkdir -p $OUT
name=$1; shift
xcrun simctl boot $SIM 2>/dev/null
xcrun simctl terminate $SIM com.ajholloway.pokevendor 2>/dev/null
# Build rule: always delete the app before an install. Its save goes with it. NOINSTALL keeps the app that is there.
if [ -z "$NOINSTALL" ]; then
  xcrun simctl uninstall $SIM com.ajholloway.pokevendor 2>/dev/null
  xcrun simctl install $SIM /Users/ajholloway/personal/PokeVendor/app/build/Build/Products/Debug-iphonesimulator/PokeVendor.app
fi
xcrun simctl launch $SIM com.ajholloway.pokevendor "$@" >/dev/null
sleep ${WAIT:-7}
xcrun simctl io $SIM screenshot $OUT/$name.png >/dev/null 2>&1
sips -Z 1100 $OUT/$name.png >/dev/null
echo $OUT/$name.png
