#!/bin/bash
# Purchases. StoreKit testing from the command line is broken in the iOS 26.5 simulator, so this uses 26.2.
# https://developer.apple.com/forums/thread/826971
source Tools/ci/common.sh
build
run_tests "iPhone 17" 26.2 -only-testing:DawnsongTests/PurchaseTests -only-testing:DawnsongUITests/PurchaseUITests
