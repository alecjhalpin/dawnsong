#!/bin/bash
# Everything except purchases, on the newest iOS.
source Tools/ci/common.sh
build
run_tests "iPhone 17" 26.5 -skip-testing:DawnsongTests/PurchaseTests -skip-testing:DawnsongUITests/PurchaseUITests -skip-testing:DawnsongUITests/LandscapeTests
