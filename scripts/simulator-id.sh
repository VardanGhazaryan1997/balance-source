#!/usr/bin/env bash
# Prints the identifier of an available simulator whose name starts with $1, newest runtime first.
set -euo pipefail
xcrun simctl list devices available --json | python3 -c '
import json, re, sys
prefix = sys.argv[1]
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    version = [int(part) for part in re.findall(r"\d+", runtime.rsplit(".", 1)[-1])]
    found += [(version, device["name"], device["udid"]) for device in devices if device["name"].startswith(prefix)]
if not found:
    sys.exit(f"No available simulator named {prefix}*")
print(max(found)[2])
' "$1"
