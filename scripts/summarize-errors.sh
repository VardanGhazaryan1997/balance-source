#!/usr/bin/env bash
# Prints the errors from the build logs in $1, short enough to copy from the run's summary page.
set -uo pipefail
for log in "$1"/*.log; do
  [ -e "$log" ] || continue
  # Build paths are shortened. The long compiler commands contain "error:" only by accident.
  errors="$(sed -E $'s/\x1b\\[[0-9;]*m//g' "$log" | grep -E '(error: |✘ |Test Case .* failed)' |
    grep -vE 'SwiftCompile|SwiftEmitModule|swift-frontend|fatalError|Build failed' |
    sed -E 's#/[^ ]*/(Packages|Applications|Extensions)/#\1/#g' | cut -c1-400 | awk '!seen[$0]++' | head -60)"
  echo "### $(basename "$log")"
  echo '```'
  echo "${errors:-No errors}"
  echo '```'
done
