#!/bin/bash
# Captures the app's scenes. usage: shots.sh <outDir> <shots-iphone|shots-ipad>
source Tools/ci/common.sh
ID=com.alechalpin.dawnsong
build
if [ "$2" = shots-ipad ]; then
  DEV="iPad Pro 13-inch (M5)"; LIGHT="today posts duets hint win habitats lifelist paywall"; DARK="today"
else
  DEV="iPhone 17 Pro Max"; LIGHT="today board posts duets hint win habitats lifelist paywall settings fresh"; DARK="today posts paywall settings"
fi
step "boot $DEV"
UDID=$(xcrun simctl list devices "iOS 26.5" available | grep -F "$DEV (" | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$UDID"; xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" build/Build/Products/Debug-iphonesimulator/Dawnsong.app
# The first launch after an install is slow, so get it out of the way.
xcrun simctl launch "$UDID" $ID -demo today > /dev/null; sleep 25

shoot() { # look, scene
  local dir="$OUT/$1" extra=-unlocked wait=6 tries=0
  mkdir -p "$dir"
  case $2 in win) wait=10 ;; paywall|fresh) extra= ;; esac
  xcrun simctl terminate "$UDID" $ID 2>/dev/null || true
  xcrun simctl launch "$UDID" $ID -demo "$2" $extra > /dev/null
  sleep $wait
  # A blank screen compresses to almost nothing. Wait for a real one.
  while xcrun simctl io "$UDID" screenshot "$dir/$2.png" 2>/dev/null; [ "$(stat -f %z "$dir/$2.png")" -lt 250000 ] && [ $tries -lt 6 ]; do
    tries=$((tries + 1)); sleep 5
  done
  step "$1/$2 retries $tries"
}
xcrun simctl ui "$UDID" appearance light; for s in $LIGHT; do shoot light "$s"; done
xcrun simctl ui "$UDID" appearance dark; for s in $DARK; do shoot dark "$s"; done
step done
