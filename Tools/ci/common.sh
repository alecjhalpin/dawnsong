# Shared by the CI scripts. Source it from the repository root.
set -euo pipefail
OUT=$1
mkdir -p "$OUT"
step() { echo "$(date +%T) $*" | tee -a "$OUT/steps.txt"; }

# Builds the app and tests for the simulator. Signed to run locally, which StoreKit testing needs.
build() {
  step build
  xcodebuild build-for-testing -project Dawnsong.xcodeproj -scheme Dawnsong \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath build ARCHS=arm64 > "$OUT/build.log" 2>&1 \
    || { grep -E 'error:|fatal' "$OUT/build.log" | sort -u | head -60 | tee "$OUT/errors.txt"; exit 1; }
  grep -E 'warning:' "$OUT/build.log" | grep dawnsong/dawnsong | sort -u | head -40 > "$OUT/warnings.txt" || true
}

# run_tests <simulator> <iOS version> <xcodebuild test filters...>
run_tests() {
  local dev=$1 os=$2 code=0; shift 2
  step "boot $dev $os"
  local id
  id=$(xcrun simctl list devices "iOS $os" available | grep -E "^ +$dev \(" | head -1 | grep -oE '[0-9A-F-]{36}')
  xcrun simctl boot "$id"; xcrun simctl bootstatus "$id" -b > /dev/null
  step test
  xcodebuild test-without-building -project Dawnsong.xcodeproj -scheme Dawnsong -destination "id=$id" \
    -derivedDataPath build -resultBundlePath "$OUT/tests.xcresult" "$@" > "$OUT/test.log" 2>&1 || code=$?
  step "tests exit $code"
  grep -E "Test Case .*(passed|failed)|error:|Executed" "$OUT/test.log" | tail -80 | tee "$OUT/tests.txt" || true
  xcrun xcresulttool export attachments --path "$OUT/tests.xcresult" --output-path "$OUT/attachments" || true
  rm -rf "$OUT/tests.xcresult"
  return $code
}
