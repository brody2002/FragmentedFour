#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

"${SWIFTLINT:-swiftlint}" lint --strict
xcodebuild test -project FragmentedFour.xcodeproj -scheme FragmentedFour \
    -destination "${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}" \
    -parallel-testing-enabled NO "$@"
