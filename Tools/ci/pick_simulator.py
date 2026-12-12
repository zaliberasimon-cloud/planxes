"""Wählt einen verfügbaren iPhone-Simulator mit iOS 26 (bevorzugt iPhone 15) und gibt seine UDID aus."""
import json
import re
import subprocess
import sys

PREFERRED = ["iPhone 15", "iPhone 16", "iPhone 17", "iPhone 16e"]

data = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))
candidates = []
for runtime, devices in data["devices"].items():
    match = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if not match or int(match.group(1)) < 26:
        continue
    version = (int(match.group(1)), int(match.group(2)))
    for device in devices:
        if device["name"].startswith("iPhone"):
            candidates.append((version, device["name"], device["udid"]))

if not candidates:
    sys.exit("Kein iOS-26-iPhone-Simulator gefunden")

def rank(item):
    version, name, _ = item
    pref = PREFERRED.index(name) if name in PREFERRED else len(PREFERRED)
    return (pref, tuple(-v for v in version))

best = sorted(candidates, key=rank)[0]
print(f"Simulator: {best[1]} iOS {best[0][0]}.{best[0][1]}", file=sys.stderr)
print(best[2])
