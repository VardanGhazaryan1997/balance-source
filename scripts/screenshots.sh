#!/usr/bin/env bash
# Captures every simulated scenario on an iPhone and an Apple Watch simulator.
# Lets someone without a Mac see the real interface. Usage: screenshots.sh <DerivedData> <output>
set -euo pipefail
products="$1/Build/Products"
output="$2"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$output"

capture() { # device app name scenario
  local bundle
  bundle="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$2/Info.plist")"
  xcrun simctl terminate "$1" "$bundle" 2>/dev/null || true
  xcrun simctl launch "$1" "$bundle" -MockScenario "$4"
  sleep 8 # Simulators give no signal when the first frame is ready.
  xcrun simctl io "$1" screenshot "$output/$3-$4.png"
}

for target in "iPhone:$products/Debug-iphonesimulator/Balance.app:iphone" \
  "Apple Watch:$products/Debug-watchsimulator/BalanceWatch.app:watch"; do
  IFS=: read -r prefix app name <<<"$target"
  device="$(bash "$here/simulator-id.sh" "$prefix")"
  xcrun simctl boot "$device" 2>/dev/null || true
  xcrun simctl bootstatus "$device"
  xcrun simctl install "$device" "$app"
  for scenario in steadyMonth unusualNight demandingWeek newUser missingNights staleData noData; do
    capture "$device" "$app" "$name" "$scenario"
  done
  if [ "$name" = iphone ]; then
    xcrun simctl ui "$device" appearance dark
    capture "$device" "$app" "iphone-dark" unusualNight
  fi
done
