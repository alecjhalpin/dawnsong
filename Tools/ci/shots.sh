#!/bin/bash
# Captures the app's scenes. usage: shots.sh <outDir> <shots-iphone|shots-ipad|shots-small>
source Tools/ci/common.sh
ID=com.alechalpin.dawnsong
build
case $2 in
  shots-ipad) DEV="iPad Pro 13-inch (M5)"; LIGHT="today posts duets hint win habitats lifelist paywall"; DARK="today" ;;
  shots-small) DEV="iPhone SE (3rd generation)"; LIGHT="fresh posts hint win paywall"; DARK="" ;;
  *) DEV="iPhone 17 Pro Max"; LIGHT="today board posts duets hint win habitats lifelist paywall settings fresh"; DARK="today posts paywall settings" ;;
esac
step "boot $DEV"
UDID=$(xcrun simctl list devices "iOS 26.5" available | grep -F "$DEV (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)
[ -n "$UDID" ] || UDID=$(xcrun simctl create "$DEV" "$DEV" "$(xcrun simctl list runtimes | grep 'iOS 26.5' | grep -oE 'com.apple.CoreSimulator.SimRuntime[^ ]+')")
xcrun simctl boot "$UDID"; xcrun simctl bootstatus "$UDID" -b > /dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install "$UDID" build/Build/Products/Debug-iphonesimulator/Dawnsong.app
# The first launch after an install is slow, so get it out of the way.
xcrun simctl launch "$UDID" $ID -demo today > /dev/null; sleep 25

shoot() { # folder, scene
  local dir="$OUT/$1" extra=-unlocked wait=6 tries=0
  mkdir -p "$dir"
  case $2 in win) wait=10 ;; paywall|fresh) extra= ;; esac
  xcrun simctl terminate "$UDID" $ID 2>/dev/null || true
  xcrun simctl launch "$UDID" $ID -demo "$2" $extra > /dev/null
  sleep $wait
  # A blank screen compresses to almost nothing. Wait for a real one.
  while xcrun simctl io "$UDID" screenshot "$dir/$2.png" 2>/dev/null; [ "$(stat -f %z "$dir/$2.png")" -lt 120000 ] && [ $tries -lt 6 ]; do
    tries=$((tries + 1)); sleep 5
  done
  step "$1/$2 retries $tries"
}
xcrun simctl ui "$UDID" appearance light; for s in $LIGHT; do shoot light "$s"; done
if [ -n "$DARK" ]; then xcrun simctl ui "$UDID" appearance dark; for s in $DARK; do shoot dark "$s"; done; xcrun simctl ui "$UDID" appearance light; fi
if [ "$2" = shots-small ]; then
  xcrun simctl ui "$UDID" content_size accessibility-large
  for s in today posts hint win paywall lifelist; do shoot largetext "$s"; done
fi
if [ "$2" = shots-ipad ]; then
  step landscape
  xcodebuild test-without-building -project Dawnsong.xcodeproj -scheme Dawnsong -destination "id=$UDID" -derivedDataPath build \
    -resultBundlePath "$OUT/l.xcresult" -only-testing:DawnsongUITests/LandscapeTests > "$OUT/landscape.log" 2>&1 || step "landscape failed"
  xcrun xcresulttool export attachments --path "$OUT/l.xcresult" --output-path "$OUT/landscape" || true
  rm -rf "$OUT/l.xcresult"; find "$OUT/landscape" -name '*.mp4' -delete || true
fi
step done
