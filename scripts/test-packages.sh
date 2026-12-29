#!/usr/bin/env bash
# Runs the tests of every Swift package. Works on Linux, macOS, and Windows under WSL or Git Bash.
# Usage: scripts/test-packages.sh [Package ...]
set -uo pipefail
cd "$(dirname "$0")/.."

if [ $# -gt 0 ]; then packages=("$@"); else packages=(); for path in Packages/*/; do packages+=("$(basename "$path")"); done; fi

failed=()
for package in "${packages[@]}"; do
  echo "== $package"
  swift test --package-path "Packages/$package" || failed+=("$package")
done

if [ ${#failed[@]} -gt 0 ]; then echo "Failed: ${failed[*]}"; exit 1; fi
echo "All ${#packages[@]} packages passed."
