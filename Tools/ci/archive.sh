#!/bin/bash
# Checks that the App Store build compiles, and that none of the test scenes are in it.
source Tools/ci/common.sh
step archive
xcodebuild archive -project Dawnsong.xcodeproj -scheme Dawnsong -destination 'generic/platform=iOS' \
  -archivePath build/Dawnsong.xcarchive CODE_SIGNING_ALLOWED=NO > "$OUT/archive.log" 2>&1 \
  || { grep -E 'error:' "$OUT/archive.log" | sort -u | head -40 | tee "$OUT/errors.txt"; exit 1; }
APP=build/Dawnsong.xcarchive/Products/Applications/Dawnsong.app
{ du -sh "$APP"; ls "$APP" | grep -vE '^(note|song)' ; plutil -p "$APP/Info.plist"; } | tee "$OUT/archive.txt"
if strings "$APP/Dawnsong" | grep -qE '^-(demo|unlocked)$'; then echo "test scenes leaked into the release build" | tee -a "$OUT/archive.txt"; exit 1; fi
step done
