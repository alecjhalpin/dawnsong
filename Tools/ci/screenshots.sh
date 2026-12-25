#!/bin/bash
# Captures every App Store scene on the largest iPhone and iPad. usage: screenshots.sh <outDir>
set -euo pipefail
OUT=$1
APP=build/Build/Products/Debug-iphonesimulator/Dawnsong.app
ID=com.alechalpin.dawnsong

capture() { # device, folder, appearance, scenes...
  local dev=$1 dir=$OUT/shots/$2 look=$3; shift 3
  mkdir -p "$dir"
  xcrun simctl boot "$dev" 2>/dev/null || true
  xcrun simctl bootstatus "$dev" -b >/dev/null
  xcrun simctl ui "$dev" appearance "$look"
  xcrun simctl status_bar "$dev" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  xcrun simctl install "$dev" "$APP"
  for scene in "$@"; do
    xcrun simctl terminate "$dev" $ID 2>/dev/null || true
    xcrun simctl launch "$dev" $ID -demo "$scene" -unlocked >/dev/null
    if [ "$scene" = win ]; then sleep 9; else sleep 4; fi
    xcrun simctl io "$dev" screenshot "$dir/$scene.png" 2>/dev/null
    echo "$dir/$scene"
  done
}

capture "iPhone 17 Pro Max" iphone light today board posts duets hint win habitats lifelist settings fresh
capture "iPhone 17 Pro Max" iphone-dark dark today posts habitats
capture "iPad Pro 13-inch (M5)" ipad light today posts duets hint win habitats lifelist
